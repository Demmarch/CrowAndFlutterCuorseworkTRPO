#define CROW_MAIN
#include <crow.h>
#include <crow/middlewares/cors.h>

#include <pqxx/pqxx>
#include <iostream>
#include <string>

#include <chrono>
#include <mutex>
#include <unordered_map>
#include <fstream>
#include <sstream>

// Хранилище времени последнего скачивания для каждого IP
std::unordered_map<std::string, std::chrono::steady_clock::time_point> offer_rate_limits;
std::mutex rl_mutex; // Мьютекс для безопасной многопоточности

// --- Вспомогательная функция ---

// Получение роли из заголовка
std::string getRoleFromHeader(const crow::request& req) {
    auto auth_header = req.get_header_value("Authorization");
    if (auth_header.find("Bearer ") == 0) {
        std::string token = auth_header.substr(7);
        auto pos = token.find(':');
        if (pos != std::string::npos) return token.substr(pos + 1);
        return token;
    }
    return "";
}

// Получение ID пользователя из заголовка
long long getUserIdFromHeader(const crow::request& req) {
    auto auth_header = req.get_header_value("Authorization");
    if (auth_header.find("Bearer ") == 0) {
        std::string token = auth_header.substr(7);
        auto pos = token.find(':');
        if (pos != std::string::npos) {
            try { return std::stoll(token.substr(0, pos)); } catch (...) { return -1; }
        }
    }
    return -1;
}

crow::response applicantReg(const crow::request& req, const std::string& conn_str) {
    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        std::string login = body["login"].s();
        std::string email = body["email"].s();
        std::string password = body["password"].s(); // Передаем сырой пароль, шифрует БД
        std::string first_name = body["first_name"].s();
        std::string last_name = body["last_name"].s();

        pqxx::result r = W.exec(
            "INSERT INTO users (login, email, password_hash, role) VALUES ($1, $2, crypt($3, gen_salt('bf')), 'applicant') RETURNING id",
            pqxx::params{login, email, password}
        );
        long long user_id = r[0][0].as<long long>();

        W.exec(
            "INSERT INTO applicants (user_id, first_name, last_name) VALUES ($1, $2, $3)",
            pqxx::params{user_id, first_name, last_name}
        );

        W.commit();
        
        return crow::response(201, crow::json::wvalue({{"status", "success"}, {"user_id", user_id}}));
    } catch (const std::exception &e) {
        return crow::response(500, e.what());
    }
}

crow::response employerReg(const crow::request& req, const std::string& conn_str) {
    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        std::string login = body["login"].s();
        std::string email = body["email"].s();
        std::string password = body["password"].s();
        std::string company_name = body["company_name"].s();

        pqxx::result r = W.exec(
            "INSERT INTO users (login, email, password_hash, role) VALUES ($1, $2, crypt($3, gen_salt('bf')), 'employer') RETURNING id",
            pqxx::params{login, email, password}
        );
        long long user_id = r[0][0].as<long long>();

        W.exec(
            "INSERT INTO employers (user_id, company_name) VALUES ($1, $2)",
            pqxx::params{user_id, company_name}
        );

        W.commit();
        
        return crow::response(201, crow::json::wvalue({{"status", "success"}, {"user_id", user_id}}));
    } catch (const std::exception &e) {
        return crow::response(500, e.what());
    }
}

crow::response employeeReg(const crow::request& req, const std::string& conn_str) {
    std::string role_req = getRoleFromHeader(req);
    if (role_req != "owner" && role_req != "manager" && role_req != "admin") {
        return crow::response(403, "Forbidden. Only admins can register employees.");
    }

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        std::string login = body["login"].s();
        std::string email = body["email"].s();
        std::string password = body["password"].s();
        std::string role = body["role"].s();

        pqxx::result r = W.exec(
            "INSERT INTO users (login, email, password_hash, role) VALUES ($1, $2, crypt($3, gen_salt('bf')), $4) RETURNING id",
            pqxx::params{login, email, password, role}
        );
        
        W.commit();
        
        return crow::response(201, crow::json::wvalue({{"status", "success"}, {"user_id", r[0][0].as<long long>()}}));
    } catch (const std::exception &e) {
        return crow::response(500, e.what());
    }
}

crow::response loginUser(const crow::request& req, const std::string& conn_str) {
    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);

        std::string login = body["login"].s();
        std::string password = body["password"].s();

        // std::cout << "Attempting login for user: " << login << std::endl;
        // std::cout << "Received password: " << password << std::endl;

        // Сверка пароля средствами БД: если crypt(введенный_пароль, хэш_из_бд) равен хэшу_из_бд, то пароль верный
        pqxx::result r = N.exec(
            "SELECT id, role FROM users WHERE login = $1 AND password_hash = crypt($2, password_hash)",
            pqxx::params{login, password}
        );

        if (r.empty()) return crow::response(401, "Invalid login or password");

        crow::json::wvalue res;
        res["status"] = "success";
        res["user_id"] = r[0]["id"].as<long long>();
        res["role"] = r[0]["role"].c_str();
        res["token"] = std::to_string(r[0]["id"].as<long long>()) + ":" + r[0]["role"].c_str();

        return crow::response(200, res);
    } catch (const std::exception &e) {
        return crow::response(500, e.what());
    }
}

// Получение данных профиля
crow::response getProfile(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    std::string role = getRoleFromHeader(req);
    if (user_id == -1 || role.empty()) return crow::response(401, "Unauthorized");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        crow::json::wvalue res;
        
        // Исправлено: используем N.exec с pqxx::params
        pqxx::result u = N.exec("SELECT login, email FROM users WHERE id = $1", pqxx::params{user_id});
        if (u.empty()) return crow::response(404, "User not found");
        
        res["login"] = u[0]["login"].c_str();
        res["email"] = u[0]["email"].c_str();
        res["role"] = role;

        // В зависимости от роли тянем доп. данные
        if (role == "applicant") {
            // Исправлено: используем N.exec с pqxx::params
            pqxx::result app = N.exec("SELECT last_name, first_name, middle_name, phone FROM applicants WHERE user_id = $1", pqxx::params{user_id});
            if (!app.empty()) {
                res["last_name"] = app[0]["last_name"].is_null() ? "" : app[0]["last_name"].c_str();
                res["first_name"] = app[0]["first_name"].is_null() ? "" : app[0]["first_name"].c_str();
                res["middle_name"] = app[0]["middle_name"].is_null() ? "" : app[0]["middle_name"].c_str();
                res["phone"] = app[0]["phone"].is_null() ? "" : app[0]["phone"].c_str();
            }
        } else if (role == "employer") {
            // Исправлено: используем N.exec с pqxx::params
            pqxx::result emp = N.exec("SELECT company_name, address, phone, description FROM employers WHERE user_id = $1", pqxx::params{user_id});
            if (!emp.empty()) {
                res["company_name"] = emp[0]["company_name"].is_null() ? "" : emp[0]["company_name"].c_str();
                res["address"] = emp[0]["address"].is_null() ? "" : emp[0]["address"].c_str();
                res["phone"] = emp[0]["phone"].is_null() ? "" : emp[0]["phone"].c_str();
                res["description"] = emp[0]["description"].is_null() ? "" : emp[0]["description"].c_str();
            }
        }

        return crow::response(200, res);
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getProfile: " << e.what();
        return crow::response(500, e.what());
    }
}

// Обновление профиля
crow::response updateProfile(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    std::string role = getRoleFromHeader(req);
    if (user_id == -1 || role.empty()) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        // Обновляем общие данные (email).
        if (body.has("email")) {
            // Исправлено: явное приведение к std::string и использование W.exec с pqxx::params
            std::string new_email = std::string(body["email"].s());
            W.exec("UPDATE users SET email = $1 WHERE id = $2", pqxx::params{new_email, user_id});
        }

        // Обновляем специфичные таблицы
        if (role == "applicant") {
            // Исправлено: явное приведение к std::string для тернарного оператора
            std::string last_name = body.has("last_name") ? std::string(body["last_name"].s()) : "";
            std::string first_name = body.has("first_name") ? std::string(body["first_name"].s()) : "";
            std::string middle_name = body.has("middle_name") ? std::string(body["middle_name"].s()) : "";
            std::string phone = body.has("phone") ? std::string(body["phone"].s()) : "";
            
            // Исправлено: W.exec вместо W.exec_params
            W.exec(
                "UPDATE applicants SET last_name = $1, first_name = $2, middle_name = $3, phone = $4 WHERE user_id = $5",
                pqxx::params{last_name, first_name, middle_name, phone, user_id}
            );
        } else if (role == "employer") {
            // Исправлено: явное приведение к std::string для тернарного оператора
            std::string company_name = body.has("company_name") ? std::string(body["company_name"].s()) : "";
            std::string address = body.has("address") ? std::string(body["address"].s()) : "";
            std::string phone = body.has("phone") ? std::string(body["phone"].s()) : "";
            std::string description = body.has("description") ? std::string(body["description"].s()) : "";

            // Исправлено: W.exec вместо W.exec_params
            W.exec(
                "UPDATE employers SET company_name = $1, address = $2, phone = $3, description = $4 WHERE user_id = $5",
                pqxx::params{company_name, address, phone, description, user_id}
            );
        }

        W.commit();
        return crow::response(200, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка updateProfile: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response getVacancies(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role.empty()) return crow::response(401, "Unauthorized");

    // Читаем параметры из URL (по умолчанию limit=30, offset=0)
    int limit = req.url_params.get("limit") ? std::stoi(req.url_params.get("limit")) : 30;
    int offset = req.url_params.get("offset") ? std::stoi(req.url_params.get("offset")) : 0;
    std::string search = req.url_params.get("search") ? req.url_params.get("search") : "";

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        // Джоиним справочник активностей и работодателей для получения полных данных
        std::string query = 
            "SELECT v.id, v.title, v.description, v.salary_min, v.salary_max, v.status, v.created_at, "
            "a.name AS activity_type, e.company_name "
            "FROM vacancies v "
            "LEFT JOIN activity_types a ON v.activity_type_id = a.id "
            "LEFT JOIN employers e ON v.employer_id = e.id "
            "WHERE v.title ILIKE $1 "; 
            // ILIKE $1 ищет совпадения без учета регистра. Если search пустой, найдет всё ('%%')

        if (role == "applicant") {
            query += " AND v.status = 'active'";
        }

        query += " ORDER BY v.created_at DESC LIMIT $2 OFFSET $3";

        // Формируем паттерн для поиска: %текст%
        std::string search_pattern = "%" + search + "%";

        pqxx::result r = N.exec(query, pqxx::params{search_pattern, limit, offset});
        
        std::vector<crow::json::wvalue> vacancies;
        for (auto row : r) {
            crow::json::wvalue vac;
            vac["id"] = row["id"].as<long long>();
            vac["title"] = row["title"].c_str();
            vac["description"] = row["description"].is_null() ? "" : row["description"].c_str();
            vac["salary_min"] = row["salary_min"].is_null() ? 0 : row["salary_min"].as<double>();
            vac["salary_max"] = row["salary_max"].is_null() ? 0 : row["salary_max"].as<double>();
            vac["status"] = row["status"].c_str();
            vac["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            vac["activity_type"] = row["activity_type"].is_null() ? "" : row["activity_type"].c_str();
            vac["company_name"] = row["company_name"].is_null() ? "" : row["company_name"].c_str();
            vacancies.push_back(std::move(vac));
        }

        return crow::response(200, crow::json::wvalue(vacancies));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Database error in getVacancies: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response getMyCvs(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        std::string query = 
            "SELECT c.id, c.title, c.description, c.is_active, c.created_at, c.activity_type_id, at.name as activity_type "
            "FROM cvs c "
            "JOIN applicants a ON c.applicant_id = a.id "
            "LEFT JOIN activity_types at ON c.activity_type_id = at.id "
            "WHERE a.user_id = $1 "
            "ORDER BY c.created_at DESC";

        // Исправлено: exec вместо exec_params
        pqxx::result r = N.exec(query, pqxx::params{user_id});
        
        std::vector<crow::json::wvalue> cvs;
        for (auto row : r) {
            crow::json::wvalue cv;
            cv["id"] = row["id"].as<long long>();
            cv["title"] = row["title"].c_str();
            cv["description"] = row["description"].is_null() ? "" : row["description"].c_str();
            cv["is_active"] = row["is_active"].as<bool>();
            cv["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            cv["activity_type_id"] = row["activity_type_id"].is_null() ? 0 : row["activity_type_id"].as<int>();
            cv["activity_type"] = row["activity_type"].is_null() ? "" : row["activity_type"].c_str();
            cvs.push_back(std::move(cv));
        }
        return crow::response(200, crow::json::wvalue(cvs));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getMyCvs: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response createCv(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        // Исправлено: exec вместо exec_params
        pqxx::result app_res = W.exec("SELECT id FROM applicants WHERE user_id = $1", pqxx::params{user_id});
        if (app_res.empty()) return crow::response(403, "Только соискатель может создавать резюме");
        long long applicant_id = app_res[0]["id"].as<long long>();

        std::string title = body["title"].s();
        std::string description = body.has("description") ? std::string(body["description"].s()) : "";
        int activity_type_id = body["activity_type_id"].i();
        bool is_active = body.has("is_active") ? body["is_active"].b() : true;

        // Исправлено: exec вместо exec_params
        W.exec(
            "INSERT INTO cvs (applicant_id, activity_type_id, title, description, is_active) "
            "VALUES ($1, $2, $3, $4, $5)",
            pqxx::params{applicant_id, activity_type_id, title, description, is_active}
        );

        W.commit();
        return crow::response(201, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка createCv: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response updateCv(const crow::request& req, int cv_id, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    std::string role = getRoleFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        // Исправлено: exec вместо exec_params
        pqxx::result check = W.exec(
            "SELECT c.id FROM cvs c JOIN applicants a ON c.applicant_id = a.id WHERE c.id = $1 AND a.user_id = $2",
            pqxx::params{cv_id, user_id}
        );
        if (check.empty() && (role != "employer" && role != "admin" && role != "owner")) return crow::response(403, "Access denied");

        std::string title = body["title"].s();
        std::string description = body.has("description") ? std::string(body["description"].s()) : "";
        int activity_type_id = body["activity_type_id"].i();
        bool is_active = body["is_active"].b();

        W.exec(
            "UPDATE cvs SET title = $1, description = $2, activity_type_id = $3, is_active = $4 WHERE id = $5",
            pqxx::params{title, description, activity_type_id, is_active, cv_id}
        );

        W.commit();
        return crow::response(200, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка updateCv: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response applyToVacancy(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        long long vacancy_id = body["vacancy_id"].i();
        long long cv_id = body["cv_id"].i();

        // Исправлено: exec вместо exec_params
        pqxx::result cv_check = W.exec("SELECT is_active FROM cvs WHERE id = $1", pqxx::params{cv_id});
        if (cv_check.empty() || !cv_check[0]["is_active"].as<bool>()) {
            return crow::response(400, "Нельзя откликнуться неактивным резюме");
        }

        // Исправлено: exec вместо exec_params
        pqxx::result check = W.exec(
            "SELECT id FROM applications WHERE vacancy_id = $1 AND cv_id = $2",
            pqxx::params{vacancy_id, cv_id}
        );
        if (!check.empty()) {
            return crow::response(400, "Вы уже откликались на эту вакансию");
        }

        // Исправлено: exec вместо exec_params
        W.exec(
            "INSERT INTO applications (vacancy_id, cv_id, status) VALUES ($1, $2, 'applied')",
            pqxx::params{vacancy_id, cv_id}
        );

        W.commit();
        return crow::response(201, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка applyToVacancy: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response getMyApplications(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        std::string query = 
            "SELECT app.id, app.status, app.created_at, "
            "v.title AS vacancy_title, e.company_name, "
            "c.title AS cv_title "
            "FROM applications app "
            "JOIN vacancies v ON app.vacancy_id = v.id "
            "JOIN employers e ON v.employer_id = e.id "
            "JOIN cvs c ON app.cv_id = c.id "
            "JOIN applicants a ON c.applicant_id = a.id "
            "WHERE a.user_id = $1 "
            "ORDER BY app.created_at DESC";

        // Исправлено: exec вместо exec_params
        pqxx::result r = N.exec(query, pqxx::params{user_id});
        
        std::vector<crow::json::wvalue> apps;
        for (auto row : r) {
            crow::json::wvalue a;
            a["id"] = row["id"].as<long long>();
            a["status"] = row["status"].c_str();
            a["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            a["vacancy_title"] = row["vacancy_title"].c_str();
            a["company_name"] = row["company_name"].c_str();
            a["cv_title"] = row["cv_title"].c_str();
            apps.push_back(std::move(a));
        }
        return crow::response(200, crow::json::wvalue(apps));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getMyApplications: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response getApplicants(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    // Доступ разрешен только сотрудникам и работодателям
    if (role != "operator" && role != "employer" && role != "manager" && role != "owner" && role != "admin") {
        return crow::response(403, "Forbidden");
    }

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        // Запрашиваем только базовые данные соискателей
        pqxx::result r = N.exec(
            "SELECT id, first_name, last_name, middle_name, phone "
            "FROM applicants "
            "ORDER BY id DESC"
        );
        
        std::vector<crow::json::wvalue> applicants;
        for (auto row : r) {
            crow::json::wvalue app;
            app["id"] = row["id"].as<long long>();
            app["first_name"] = row["first_name"].is_null() ? "" : row["first_name"].c_str();
            app["last_name"] = row["last_name"].is_null() ? "" : row["last_name"].c_str();
            app["middle_name"] = row["middle_name"].is_null() ? "" : row["middle_name"].c_str();
            app["phone"] = row["phone"].is_null() ? "" : row["phone"].c_str();
            
            applicants.push_back(std::move(app));
        }

        return crow::response(200, crow::json::wvalue(applicants));
    } catch (const std::exception &e) {
        // Логируем ошибку на сервере для дебага
        CROW_LOG_ERROR << "Ошибка getApplicants: " << e.what();
        return crow::response(500, e.what());
    }
}

// Получить свои вакансии (Работодатель)
crow::response getMyVacancies(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        pqxx::result emp_r = N.exec("SELECT id FROM employers WHERE user_id = $1", pqxx::params{user_id});
        if (emp_r.empty()) return crow::response(403, "Access denied. Not an employer.");
        long long emp_id = emp_r[0][0].as<long long>();

        std::string query = 
            "SELECT v.id, v.title, v.description, v.salary_min::int, v.salary_max::int, v.status, v.created_at, "
            "a.name AS activity_type, e.company_name "
            "FROM vacancies v "
            "LEFT JOIN activity_types a ON v.activity_type_id = a.id "
            "LEFT JOIN employers e ON v.employer_id = e.id "
            "WHERE v.employer_id = $1 "
            "ORDER BY v.created_at DESC";

        pqxx::result r = N.exec(query, pqxx::params{emp_id});
        
        std::vector<crow::json::wvalue> vacancies;
        for (auto row : r) {
            crow::json::wvalue vac;
            vac["id"] = row["id"].as<long long>();
            vac["title"] = row["title"].c_str();
            vac["description"] = row["description"].is_null() ? "" : row["description"].c_str();
            vac["salary_min"] = row["salary_min"].is_null() ? 0 : row["salary_min"].as<int>();
            vac["salary_max"] = row["salary_max"].is_null() ? 0 : row["salary_max"].as<int>();
            vac["status"] = row["status"].c_str();
            vac["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            vac["activity_type"] = row["activity_type"].is_null() ? "" : row["activity_type"].c_str();
            vac["company_name"] = row["company_name"].is_null() ? "" : row["company_name"].c_str();
            vacancies.push_back(std::move(vac));
        }
        return crow::response(200, crow::json::wvalue(vacancies));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getMyVacancies: " << e.what();
        return crow::response(500, e.what());
    }
}

// Создать вакансию (POST)
crow::response createVacancy(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);
        
        pqxx::result emp_r = W.exec("SELECT id FROM employers WHERE user_id = $1", pqxx::params{user_id});
        if (emp_r.empty()) return crow::response(403, "Not an employer");
        long long emp_id = emp_r[0][0].as<long long>();

        std::string title = std::string(body["title"].s());
        std::string description = body.has("description") ? std::string(body["description"].s()) : "";
        int activity_type_id = body["activity_type_id"].i();
        int salary_min = body.has("salary_min") ? body["salary_min"].i() : 0;
        int salary_max = body.has("salary_max") ? body["salary_max"].i() : 0;
        std::string status = body.has("status") ? std::string(body["status"].s()) : "draft";

        W.exec(
            "INSERT INTO vacancies (employer_id, activity_type_id, title, description, salary_min, salary_max, status) "
            "VALUES ($1, $2, $3, $4, $5, $6, $7)",
            pqxx::params{emp_id, activity_type_id, title, description, salary_min, salary_max, status}
        );

        W.commit();
        return crow::response(201, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка createVacancy: " << e.what();
        return crow::response(500, e.what());
    }
}

// Обновить вакансию (PUT) - здесь же мы будем менять статус на closed/archived
crow::response updateVacancy(const crow::request& req, int vac_id, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    std::string role = getRoleFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        // Проверяем, принадлежит ли вакансия работодателю
        pqxx::result check = W.exec(
            "SELECT v.id FROM vacancies v JOIN employers e ON v.employer_id = e.id WHERE v.id = $1 AND e.user_id = $2",
            pqxx::params{vac_id, user_id}
        );
        if (check.empty() && (role != "employer" && role != "admin" && role != "owner")) return crow::response(403, "Access denied");

        std::string title = std::string(body["title"].s());
        std::string description = body.has("description") ? std::string(body["description"].s()) : "";
        int activity_type_id = body["activity_type_id"].i();
        int salary_min = body.has("salary_min") ? body["salary_min"].i() : 0;
        int salary_max = body.has("salary_max") ? body["salary_max"].i() : 0;
        std::string status = std::string(body["status"].s());

        W.exec(
            "UPDATE vacancies SET title = $1, description = $2, activity_type_id = $3, salary_min = $4, salary_max = $5, status = $6 WHERE id = $7",
            pqxx::params{title, description, activity_type_id, salary_min, salary_max, status, vac_id}
        );

        W.commit();
        return crow::response(200, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка updateVacancy: " << e.what();
        return crow::response(500, e.what());
    }
}

// Получить активные резюме конкретного соискателя
crow::response getApplicantCvs(const crow::request& req, int applicant_id, const std::string& conn_str) {
    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        pqxx::result r = N.exec(
            "SELECT c.id, c.title, c.description, at.name as activity_type "
            "FROM cvs c "
            "LEFT JOIN activity_types at ON c.activity_type_id = at.id "
            "WHERE c.applicant_id = $1 AND c.is_active = true",
            pqxx::params{applicant_id}
        );
        
        std::vector<crow::json::wvalue> cvs;
        for (auto row : r) {
            crow::json::wvalue cv;
            cv["id"] = row["id"].as<long long>();
            cv["title"] = row["title"].c_str();
            cv["description"] = row["description"].is_null() ? "" : row["description"].c_str();
            cv["activity_type"] = row["activity_type"].is_null() ? "" : row["activity_type"].c_str();
            cvs.push_back(std::move(cv));
        }
        return crow::response(200, crow::json::wvalue(cvs));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getApplicantCvs: " << e.what();
        return crow::response(500, e.what());
    }
}

// Создание Оффера (Работодатель сам создает отклик со статусом 'offer')
crow::response createOffer(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        long long vacancy_id = body["vacancy_id"].i();
        long long cv_id = body["cv_id"].i();

        // Проверяем, что вакансия принадлежит этому работодателю
        pqxx::result vac_check = W.exec(
            "SELECT v.id FROM vacancies v JOIN employers e ON v.employer_id = e.id WHERE v.id = $1 AND e.user_id = $2",
            pqxx::params{vacancy_id, user_id}
        );
        if (vac_check.empty()) return crow::response(403, "You can only make offers for your own vacancies");

        // Проверяем, нет ли уже отклика/оффера
        pqxx::result check = W.exec(
            "SELECT id FROM applications WHERE vacancy_id = $1 AND cv_id = $2",
            pqxx::params{vacancy_id, cv_id}
        );
        if (!check.empty()) return crow::response(400, "Кандидату уже сделано предложение или он уже откликнулся");

        W.exec(
            "INSERT INTO applications (vacancy_id, cv_id, status) VALUES ($1, $2, 'offer')",
            pqxx::params{vacancy_id, cv_id}
        );

        W.commit();
        return crow::response(201, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка createOffer: " << e.what();
        return crow::response(500, e.what());
    }
}

// Получить все отклики на свои вакансии
crow::response getEmployerApplications(const crow::request& req, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        std::string query = 
            "SELECT app.id, app.status, app.created_at, "
            "v.title AS vacancy_title, c.title AS cv_title, "
            "appc.first_name, appc.last_name, appc.phone "
            "FROM applications app "
            "JOIN vacancies v ON app.vacancy_id = v.id "
            "JOIN cvs c ON app.cv_id = c.id "
            "JOIN applicants appc ON c.applicant_id = appc.id "
            "JOIN employers e ON v.employer_id = e.id "
            "WHERE e.user_id = $1 "
            "ORDER BY app.created_at DESC";

        pqxx::result r = N.exec(query, pqxx::params{user_id});
        
        std::vector<crow::json::wvalue> apps;
        for (auto row : r) {
            crow::json::wvalue a;
            a["id"] = row["id"].as<long long>();
            a["status"] = row["status"].c_str();
            a["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            a["vacancy_title"] = row["vacancy_title"].c_str();
            a["cv_title"] = row["cv_title"].c_str();
            a["applicant_name"] = std::string(row["first_name"].c_str()) + " " + row["last_name"].c_str();
            a["phone"] = row["phone"].is_null() ? "" : row["phone"].c_str();
            apps.push_back(std::move(a));
        }
        return crow::response(200, crow::json::wvalue(apps));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getEmployerApplications: " << e.what();
        return crow::response(500, e.what());
    }
}

// Изменить статус отклика (review, interview, rejected)
crow::response updateApplicationStatus(const crow::request& req, int app_id, const std::string& conn_str) {
    long long user_id = getUserIdFromHeader(req);
    if (user_id == -1) return crow::response(401, "Unauthorized");

    auto body = crow::json::load(req.body);
    if (!body || !body.has("status")) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        std::string new_status = std::string(body["status"].s());

        // Проверяем, что отклик ведет на вакансию этого работодателя
        pqxx::result check = W.exec(
            "SELECT app.id FROM applications app "
            "JOIN vacancies v ON app.vacancy_id = v.id "
            "JOIN employers e ON v.employer_id = e.id "
            "WHERE app.id = $1 AND e.user_id = $2",
            pqxx::params{app_id, user_id}
        );
        if (check.empty()) return crow::response(403, "Access denied");

        W.exec(
            "UPDATE applications SET status = $1 WHERE id = $2",
            pqxx::params{new_status, app_id}
        );

        W.commit();
        return crow::response(200, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка updateApplicationStatus: " << e.what();
        return crow::response(500, e.what());
    }
}

crow::response searchActiveCvs(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "employer" && role != "operator" && role != "manager" && role != "owner") {
        return crow::response(403, "Forbidden");
    }

    // Читаем параметр поиска (если есть)
    std::string search = req.url_params.get("search") ? req.url_params.get("search") : "";
    std::string search_pattern = "%" + search + "%";

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);

        std::string query = 
            "SELECT c.id, c.title, c.description, c.created_at, "
            "at.name AS activity_type, "
            "a.id AS applicant_id, a.first_name, a.last_name, a.middle_name "
            "FROM cvs c "
            "JOIN applicants a ON c.applicant_id = a.id "
            "LEFT JOIN activity_types at ON c.activity_type_id = at.id "
            "WHERE c.is_active = true "
            "AND (c.title ILIKE $1 OR c.description ILIKE $1 OR at.name ILIKE $1) "
            "ORDER BY c.created_at DESC LIMIT 100"; // Лимит для безопасности

        pqxx::result r = N.exec(query, pqxx::params{search_pattern});
        
        std::vector<crow::json::wvalue> cvs;
        for (auto row : r) {
            crow::json::wvalue cv;
            cv["id"] = row["id"].as<long long>();
            cv["title"] = row["title"].c_str();
            cv["description"] = row["description"].is_null() ? "" : row["description"].c_str();
            cv["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            cv["activity_type"] = row["activity_type"].is_null() ? "" : row["activity_type"].c_str();

            // Склеиваем ФИО
            std::string f_name = row["first_name"].is_null() ? "" : row["first_name"].c_str();
            std::string l_name = row["last_name"].is_null() ? "" : row["last_name"].c_str();
            std::string m_name = row["middle_name"].is_null() ? "" : row["middle_name"].c_str();
            std::string full_name = l_name;
            if (!f_name.empty()) full_name += " " + f_name;
            if (!m_name.empty()) full_name += " " + m_name;

            cv["applicant_id"] = row["applicant_id"].as<long long>();
            cv["applicant_name"] = full_name.empty() ? "Неизвестно" : full_name;

            cvs.push_back(std::move(cv));
        }
        return crow::response(200, crow::json::wvalue(cvs));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка searchActiveCvs: " << e.what();
        return crow::response(500, e.what());
    }
}

// Получить всех сотрудников (кроме owner) для управления
crow::response getEmployeesForAdmin(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "admin" && role != "owner") return crow::response(403, "Access denied");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        // Админ не должен видеть или менять owner'а
        pqxx::result r = N.exec(
            "SELECT id, login, email, role, created_at FROM users WHERE role NOT IN ('owner', 'applicant', 'employer') ORDER BY id DESC"
        );
        
        std::vector<crow::json::wvalue> users;
        for (auto row : r) {
            crow::json::wvalue u;
            u["id"] = row["id"].as<long long>();
            u["login"] = row["login"].c_str();
            u["email"] = row["email"].is_null() ? "" : row["email"].c_str();
            u["role"] = row["role"].c_str();
            u["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            users.push_back(std::move(u));
        }
        return crow::response(200, crow::json::wvalue(users));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getEmployeesForAdmin: " << e.what();
        return crow::response(500, e.what());
    }
}

// Принудительная смена пароля и роли
crow::response adminUpdateUser(const crow::request& req, int target_id, const std::string& conn_str) {
    std::string current_role = getRoleFromHeader(req);
    if (current_role != "admin" && current_role != "owner") return crow::response(403, "Access denied");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        // Защита: нельзя менять owner'а
        pqxx::result check = W.exec("SELECT role FROM users WHERE id = $1", pqxx::params{target_id});
        if (check.empty()) return crow::response(404, "User not found");
        if (std::string(check[0]["role"].c_str()) == "owner") return crow::response(403, "Cannot modify owner");

        if (body.has("password")) {
            std::string new_pwd = std::string(body["password"].s());
            W.exec("UPDATE users SET password_hash = crypt($1, gen_salt('bf')) WHERE id = $2", pqxx::params{new_pwd, target_id});
        }

        if (body.has("login")) {
            std::string new_login = std::string(body["login"].s());
            W.exec("UPDATE users SET login = $1 WHERE id = $2", pqxx::params{new_login, target_id});
        }
        
        if (body.has("role")) {
            std::string new_role = std::string(body["role"].s());
            if (new_role == "owner" || new_role == "employer" || new_role == "applicant") {
                return crow::response(400, "Invalid role assignment");
            }
            W.exec("UPDATE users SET role = $1 WHERE id = $2", pqxx::params{new_role, target_id});
        }

        W.commit();
        return crow::response(200, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка adminUpdateUser: " << e.what();
        return crow::response(500, e.what());
    }
}

// Создание сделки
crow::response createDeal(const crow::request& req, const std::string& conn_str) {
    long long operator_id = getUserIdFromHeader(req);
    std::string role = getRoleFromHeader(req);
    if (role != "operator" && role != "manager" && role != "owner") return crow::response(403, "Access denied");

    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        long long app_id = body["application_id"].i();
        double comm = body["commission_amount"].d();

        // Статус жестко 'pending', дата проставляется сервером
        W.exec(
            "INSERT INTO deals (application_id, operator_id, commission_amount, status, deal_date) "
            "VALUES ($1, $2, $3, 'pending', NOW())",
            pqxx::params{app_id, operator_id, comm}
        );

        W.commit();
        return crow::response(201, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка createDeal: " << e.what();
        return crow::response(500, e.what());
    }
}

// Изменение статуса сделки
crow::response updateDealStatus(const crow::request& req, int deal_id, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    auto body = crow::json::load(req.body);
    if (!body || !body.has("status")) return crow::response(400, "Invalid JSON");

    std::string new_status = std::string(body["status"].s());

    // Права доступа
    if (new_status == "paid" && role != "accountant" && role != "owner") {
        return crow::response(403, "Only accountants and owners can mark deals as paid");
    }
    if (new_status == "cancelled" && role != "operator" && role != "manager" && role != "accountant" && role != "owner") {
        return crow::response(403, "Access denied");
    }

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        if (new_status == "paid") {
            W.exec("UPDATE deals SET status = $1, payment_date = NOW() WHERE id = $2", pqxx::params{new_status, deal_id});
        } else {
            W.exec("UPDATE deals SET status = $1 WHERE id = $2", pqxx::params{new_status, deal_id});
        }

        W.commit();
        return crow::response(200, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка updateDealStatus: " << e.what();
        return crow::response(500, e.what());
    }
}

// ERP: Получить всех работодателей
crow::response getEmployersForErp(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "operator" && role != "manager" && role != "admin" && role != "owner") return crow::response(403, "Forbidden");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        pqxx::result r = N.exec("SELECT id, company_name, phone, address FROM employers ORDER BY id DESC");
        
        std::vector<crow::json::wvalue> employers;
        for (auto row : r) {
            crow::json::wvalue e;
            e["id"] = row["id"].as<long long>();
            e["company_name"] = row["company_name"].is_null() ? "" : row["company_name"].c_str();
            e["phone"] = row["phone"].is_null() ? "" : row["phone"].c_str();
            e["address"] = row["address"].is_null() ? "" : row["address"].c_str();
            employers.push_back(std::move(e));
        }
        return crow::response(200, crow::json::wvalue(employers));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getEmployersForErp: " << e.what();
        return crow::response(500, e.what());
    }
}

// ERP: Получить ВСЕ резюме соискателя (включая скрытые)
crow::response getApplicantCvsForErp(const crow::request& req, int applicant_id, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "operator" && role != "manager" && role != "admin" && role != "owner") return crow::response(403, "Forbidden");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        pqxx::result r = N.exec(
            "SELECT c.id, c.title, c.description, c.is_active, c.created_at, c.activity_type_id, at.name as activity_type "
            "FROM cvs c LEFT JOIN activity_types at ON c.activity_type_id = at.id "
            "WHERE c.applicant_id = $1 ORDER BY c.id DESC", 
            pqxx::params{applicant_id}
        );
        
        std::vector<crow::json::wvalue> cvs;
        for (auto row : r) {
            crow::json::wvalue cv;
            cv["id"] = row["id"].as<long long>();
            cv["title"] = row["title"].c_str();
            cv["description"] = row["description"].is_null() ? "" : row["description"].c_str();
            cv["is_active"] = row["is_active"].as<bool>();
            cv["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            cv["activity_type_id"] = row["activity_type_id"].is_null() ? 0 : row["activity_type_id"].as<int>();
            cv["activity_type"] = row["activity_type"].is_null() ? "" : row["activity_type"].c_str();
            cvs.push_back(std::move(cv));
        }
        return crow::response(200, crow::json::wvalue(cvs));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getApplicantCvsForErp: " << e.what();
        return crow::response(500, e.what());
    }
}

// ERP: Получить ВСЕ вакансии работодателя (включая черновики и архив)
crow::response getEmployerVacanciesForErp(const crow::request& req, int employer_id, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "operator" && role != "manager" && role != "admin" && role != "owner") return crow::response(403, "Forbidden");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        pqxx::result r = N.exec(
            "SELECT v.id, v.title, v.description, v.salary_min::int, v.salary_max::int, v.status, v.created_at, "
            "a.name AS activity_type, e.company_name "
            "FROM vacancies v "
            "LEFT JOIN activity_types a ON v.activity_type_id = a.id "
            "LEFT JOIN employers e ON v.employer_id = e.id "
            "WHERE v.employer_id = $1 ORDER BY v.id DESC", 
            pqxx::params{employer_id}
        );
        
        std::vector<crow::json::wvalue> vacancies;
        for (auto row : r) {
            crow::json::wvalue vac;
            vac["id"] = row["id"].as<long long>();
            vac["title"] = row["title"].c_str();
            vac["description"] = row["description"].is_null() ? "" : row["description"].c_str();
            vac["salary_min"] = row["salary_min"].is_null() ? 0 : row["salary_min"].as<int>();
            vac["salary_max"] = row["salary_max"].is_null() ? 0 : row["salary_max"].as<int>();
            vac["status"] = row["status"].c_str();
            vac["created_at"] = row["created_at"].is_null() ? "" : row["created_at"].c_str();
            vac["activity_type"] = row["activity_type"].is_null() ? "" : row["activity_type"].c_str();
            vac["company_name"] = row["company_name"].is_null() ? "" : row["company_name"].c_str();
            vacancies.push_back(std::move(vac));
        }
        return crow::response(200, crow::json::wvalue(vacancies));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getEmployerVacanciesForErp: " << e.what();
        return crow::response(500, e.what());
    }
}

// Получить все сделки (Для ERP)
crow::response getDeals(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "operator" && role != "manager" && role != "accountant" && role != "owner" && role != "admin") return crow::response(403, "Forbidden");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        std::string query = 
            "SELECT d.id, d.commission_amount, d.status, d.deal_date, d.payment_date, "
            "app.id AS application_id, v.title AS vacancy_title, e.company_name, "
            "appc.first_name, appc.last_name, u.login AS operator_login "
            "FROM deals d "
            "JOIN applications app ON d.application_id = app.id "
            "JOIN vacancies v ON app.vacancy_id = v.id "
            "JOIN employers e ON v.employer_id = e.id "
            "JOIN cvs c ON app.cv_id = c.id "
            "JOIN applicants appc ON c.applicant_id = appc.id "
            "JOIN users u ON d.operator_id = u.id "
            "ORDER BY d.deal_date DESC";

        pqxx::result r = N.exec(query);
        
        std::vector<crow::json::wvalue> deals;
        for (auto row : r) {
            crow::json::wvalue d;
            d["id"] = row["id"].as<long long>();
            d["commission_amount"] = row["commission_amount"].as<double>();
            d["status"] = row["status"].c_str();
            d["deal_date"] = row["deal_date"].is_null() ? "" : row["deal_date"].c_str();
            d["payment_date"] = row["payment_date"].is_null() ? "" : row["payment_date"].c_str();
            d["application_id"] = row["application_id"].as<long long>();
            d["vacancy_title"] = row["vacancy_title"].c_str();
            d["company_name"] = row["company_name"].c_str();
            
            std::string fn = row["first_name"].is_null() ? "" : row["first_name"].c_str();
            std::string ln = row["last_name"].is_null() ? "" : row["last_name"].c_str();
            d["applicant_name"] = ln + " " + fn;
            d["operator_login"] = row["operator_login"].c_str();
            
            deals.push_back(std::move(d));
        }
        return crow::response(200, crow::json::wvalue(deals));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getDeals: " << e.what();
        return crow::response(500, e.what());
    }
}

// Получить успешные отклики (Офферы), по которым еще нет сделки
crow::response getOffersForDeals(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "operator" && role != "manager" && role != "owner") return crow::response(403, "Forbidden");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        std::string query = 
            "SELECT app.id, v.title AS vacancy_title, e.company_name, "
            "appc.first_name, appc.last_name "
            "FROM applications app "
            "JOIN vacancies v ON app.vacancy_id = v.id "
            "JOIN employers e ON v.employer_id = e.id "
            "JOIN cvs c ON app.cv_id = c.id "
            "JOIN applicants appc ON c.applicant_id = appc.id "
            "WHERE app.status = 'offer' AND app.id NOT IN (SELECT application_id FROM deals) "
            "ORDER BY app.created_at DESC";

        pqxx::result r = N.exec(query);
        
        std::vector<crow::json::wvalue> offers;
        for (auto row : r) {
            crow::json::wvalue o;
            o["id"] = row["id"].as<long long>();
            o["vacancy_title"] = row["vacancy_title"].c_str();
            
            // Сохраняем значения в std::string перед добавлением в JSON
            std::string company_name = row["company_name"].c_str();
            o["company_name"] = company_name;
            
            std::string fn = row["first_name"].is_null() ? "" : row["first_name"].c_str();
            std::string ln = row["last_name"].is_null() ? "" : row["last_name"].c_str();
            std::string applicant_name = ln + (fn.empty() ? "" : " " + fn);
            o["applicant_name"] = applicant_name;
            
            // Используем локальные переменные для конкатенации
            o["display_text"] = company_name + " -> " + applicant_name;
            
            offers.push_back(std::move(o));
        }
        return crow::response(200, crow::json::wvalue(offers));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getOffersForDeals: " << e.what();
        return crow::response(500, e.what());
    }
}

// Создать новый тип активности (Справочники)
crow::response createActivityType(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "manager" && role != "owner") return crow::response(403, "Access denied");

    auto body = crow::json::load(req.body);
    if (!body || !body.has("name")) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        std::string name = std::string(body["name"].s());

        W.exec(
            "INSERT INTO activity_types (name) VALUES ($1)",
            pqxx::params{name}
        );

        W.commit();
        return crow::response(201, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка createActivityType: " << e.what();
        return crow::response(500, e.what());
    }
}

// Изменить существующий тип активности
crow::response updateActivityType(const crow::request& req, int type_id, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "manager" && role != "owner") return crow::response(403, "Access denied");

    auto body = crow::json::load(req.body);
    if (!body || !body.has("name")) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        std::string name = std::string(body["name"].s());

        W.exec(
            "UPDATE activity_types SET name = $1 WHERE id = $2",
            pqxx::params{name, type_id}
        );

        W.commit();
        return crow::response(200, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка updateActivityType: " << e.what();
        return crow::response(500, e.what());
    }
}

// Получить финансовый отчет (только оплаченные сделки)
crow::response getFinances(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    // Доступ строго для бухгалтера и владельца
    if (role != "accountant" && role != "owner") return crow::response(403, "Access denied");

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        // Запрашиваем только оплаченные сделки (status = 'paid')
        std::string query = 
            "SELECT d.id, d.commission_amount, d.payment_date, "
            "v.title AS vacancy_title, e.company_name, u.login AS operator_login "
            "FROM deals d "
            "JOIN applications app ON d.application_id = app.id "
            "JOIN vacancies v ON app.vacancy_id = v.id "
            "JOIN employers e ON v.employer_id = e.id "
            "JOIN users u ON d.operator_id = u.id "
            "WHERE d.status = 'paid' "
            "ORDER BY d.payment_date DESC";

        pqxx::result r = N.exec(query);
        
        double total_revenue = 0.0;
        std::vector<crow::json::wvalue> transactions;
        
        for (auto row : r) {
            crow::json::wvalue t;
            t["id"] = row["id"].as<long long>();
            double comm = row["commission_amount"].as<double>();
            t["commission_amount"] = comm;
            total_revenue += comm; // Считаем общую выручку прямо на лету
            
            t["payment_date"] = row["payment_date"].is_null() ? "" : row["payment_date"].c_str();
            t["vacancy_title"] = row["vacancy_title"].c_str();
            t["company_name"] = row["company_name"].c_str();
            t["operator_login"] = row["operator_login"].c_str();
            
            transactions.push_back(std::move(t));
        }
        
        // Возвращаем объект с общей суммой и массивом транзакций
        crow::json::wvalue response_data;
        response_data["total_revenue"] = total_revenue;
        response_data["transactions"] = std::move(transactions);

        return crow::response(200, response_data);
    } catch (const std::exception &e) {
        CROW_LOG_ERROR << "Ошибка getFinances: " << e.what();
        return crow::response(500, e.what());
    }
}

int main() {
    crow::App<crow::CORSHandler> app;

    auto& cors = app.get_middleware<crow::CORSHandler>();
    cors.global()
        .headers("Origin", "Content-Type", "Accept", "Authorization")
        .methods("POST"_method, "GET"_method, "OPTIONS"_method, "PUT"_method)
        .origin("*");

    std::string conn_str = "dbname=TRPO_EmploymentAgency user=postgres password=demmarc host=127.0.0.1 port=5432";

    CROW_ROUTE(app, "/api/register/applicant").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return applicantReg(req, conn_str); });

    CROW_ROUTE(app, "/api/register/employer").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return employerReg(req, conn_str); });

    CROW_ROUTE(app, "/api/register/employee").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return employeeReg(req, conn_str); });

    CROW_ROUTE(app, "/api/login").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return loginUser(req, conn_str); });

    CROW_ROUTE(app, "/api/vacancies").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { 
            try {
                return getVacancies(req, conn_str); 
            } catch (const std::exception& e) {
                // Выводим ошибку в консоль сервера
                CROW_LOG_ERROR << "CRITICAL ERROR in /api/vacancies: " << e.what();
                // Возвращаем текст ошибки во Flutter
                return crow::response(500, std::string("Server Error: ") + e.what());
            } catch (...) {
                CROW_LOG_ERROR << "UNKNOWN ERROR in /api/vacancies";
                return crow::response(500, "Unknown Error");
            }
        });

    CROW_ROUTE(app, "/api/applicants").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { 
            try {
                return getApplicants(req, conn_str);
            } catch (const std::exception& e) {
                CROW_LOG_ERROR << "CRITICAL ERROR in /api/applicants: " << e.what();
                return crow::response(500, e.what());
            }    
        });

    CROW_ROUTE(app, "/api/download/offer")
    ([](const crow::request& req, crow::response& res) {
        std::string ip = req.remote_ip_address;
        
        // Проверка на спам (Кулдаун 10 секунд для одного IP)
        {
            std::lock_guard<std::mutex> lock(rl_mutex);
            auto it = offer_rate_limits.find(ip);
            if (it != offer_rate_limits.end()) {
                auto now = std::chrono::steady_clock::now();
                auto duration = std::chrono::duration_cast<std::chrono::seconds>(now - it->second).count();
                if (duration < 10) { 
                    res.code = 429; // Too Many Requests
                    res.body = "Пожалуйста, подождите 10 секунд перед следующим скачиванием.";
                    res.end();
                    return;
                }
            }
            offer_rate_limits[ip] = std::chrono::steady_clock::now();
        }

        // Чтение и отдача файла
        std::ifstream file("Dump.pdf", std::ios::binary);
        if (!file.is_open()) {
            res.code = 404;
            res.body = "Файл Dump.pdf не найден на сервере.";
            res.end();
            return;
        }

        std::ostringstream contents;
        contents << file.rdbuf();
        
        res.set_header("Content-Type", "application/pdf");
        // Заголовок, заставляющий браузер именно СКАЧАТЬ файл, а не просто открыть
        res.set_header("Content-Disposition", "attachment; filename=\"Dump.pdf\"");
        res.body = contents.str();
        res.end();
    });

    CROW_ROUTE(app, "/api/my-cvs").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getMyCvs(req, conn_str); });

    CROW_ROUTE(app, "/api/cvs").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return createCv(req, conn_str); });

    // Обрати внимание: тут мы передаем параметр <int> в URL
    CROW_ROUTE(app, "/api/cvs/<int>").methods(crow::HTTPMethod::PUT)
        ([&conn_str](const crow::request& req, int cv_id) { return updateCv(req, cv_id, conn_str); });

    CROW_ROUTE(app, "/api/apply").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return applyToVacancy(req, conn_str); });

    CROW_ROUTE(app, "/api/my-applications").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getMyApplications(req, conn_str); });

    CROW_ROUTE(app, "/api/activity-types").methods(crow::HTTPMethod::GET)
    ([&conn_str]() {
        try {
            pqxx::connection C(conn_str);
            pqxx::nontransaction N(C);
            pqxx::result r = N.exec("SELECT id, name FROM activity_types ORDER BY name");
            
            std::vector<crow::json::wvalue> types;
            for (auto row : r) {
                crow::json::wvalue t;
                t["id"] = row["id"].as<int>();
                t["name"] = row["name"].c_str();
                types.push_back(std::move(t));
            }
            return crow::response(200, crow::json::wvalue(types));
        } catch (const std::exception &e) {
            CROW_LOG_ERROR << "Ошибка в /api/activity-types: " << e.what();
            return crow::response(500, e.what());
        }
    });

    CROW_ROUTE(app, "/api/profile").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getProfile(req, conn_str); });

    CROW_ROUTE(app, "/api/profile").methods(crow::HTTPMethod::PUT)
        ([&conn_str](const crow::request& req) { return updateProfile(req, conn_str); });

    // Вакансии работодателя
    CROW_ROUTE(app, "/api/my-vacancies").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getMyVacancies(req, conn_str); });

    CROW_ROUTE(app, "/api/vacancies").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return createVacancy(req, conn_str); });

    CROW_ROUTE(app, "/api/vacancies/<int>").methods(crow::HTTPMethod::PUT)
        ([&conn_str](const crow::request& req, int vac_id) { return updateVacancy(req, vac_id, conn_str); });

    // Соискатели и Офферы
    CROW_ROUTE(app, "/api/applicants/<int>/cvs").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req, int applicant_id) { return getApplicantCvs(req, applicant_id, conn_str); });

    CROW_ROUTE(app, "/api/offer").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return createOffer(req, conn_str); });

    // Входящие отклики
    CROW_ROUTE(app, "/api/employer-applications").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getEmployerApplications(req, conn_str); });

    CROW_ROUTE(app, "/api/applications/<int>/status").methods(crow::HTTPMethod::PUT)
        ([&conn_str](const crow::request& req, int app_id) { return updateApplicationStatus(req, app_id, conn_str); });

    CROW_ROUTE(app, "/api/search-cvs").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return searchActiveCvs(req, conn_str); });

    CROW_ROUTE(app, "/api/admin/users").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getEmployeesForAdmin(req, conn_str); });

    CROW_ROUTE(app, "/api/admin/users/<int>").methods(crow::HTTPMethod::PUT)
        ([&conn_str](const crow::request& req, int target_id) { return adminUpdateUser(req, target_id, conn_str); });

    CROW_ROUTE(app, "/api/deals").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return createDeal(req, conn_str); });

    CROW_ROUTE(app, "/api/deals/<int>/status").methods(crow::HTTPMethod::PUT)
        ([&conn_str](const crow::request& req, int deal_id) { return updateDealStatus(req, deal_id, conn_str); });

    CROW_ROUTE(app, "/api/erp/employers").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getEmployersForErp(req, conn_str); });

    CROW_ROUTE(app, "/api/erp/applicants/<int>/cvs").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req, int applicant_id) { return getApplicantCvsForErp(req, applicant_id, conn_str); });

    CROW_ROUTE(app, "/api/erp/employers/<int>/vacancies").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req, int employer_id) { return getEmployerVacanciesForErp(req, employer_id, conn_str); });

    CROW_ROUTE(app, "/api/deals").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getDeals(req, conn_str); });

    CROW_ROUTE(app, "/api/erp/offers-for-deals").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getOffersForDeals(req, conn_str); });

    CROW_ROUTE(app, "/api/erp/activity-types").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return createActivityType(req, conn_str); });

    CROW_ROUTE(app, "/api/erp/activity-types/<int>").methods(crow::HTTPMethod::PUT)
        ([&conn_str](const crow::request& req, int type_id) { return updateActivityType(req, type_id, conn_str); });

    CROW_ROUTE(app, "/api/erp/finances").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getFinances(req, conn_str); });

    std::cout << "Server starting on http://localhost:8080" << std::endl;
    app.port(8080).multithreaded().run();
    return 0;
}
