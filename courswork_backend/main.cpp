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

// Получение роли из заголовка (имитация проверки токена)
std::string getRoleFromHeader(const crow::request& req) {
    auto auth_header = req.get_header_value("Authorization");
    if (auth_header.find("Bearer ") == 0) {
        return auth_header.substr(7);
    }
    return "";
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
        res["token"] = std::string(r[0]["role"].c_str());

        return crow::response(200, res);
    } catch (const std::exception &e) {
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
        return crow::response(500, e.what());
    }
}

crow::response getMyCvs(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    // TODO: В идеале здесь нужно извлекать user_id из токена. 
    // Пока сделаем заглушку-хардкод для тестирования (user_id = 1), 
    // так как в нашей упрощенной авторизации мы не передаем user_id в хидерах.
    long long mock_user_id = 1; // ЗАМЕНИТЬ ПОТОМ НА РЕАЛЬНЫЙ ID ИЗ ТОКЕНА

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        pqxx::result r = N.exec(
            "SELECT c.id, c.title FROM cvs c "
            "JOIN applicants a ON c.applicant_id = a.id "
            "WHERE a.user_id = $1 AND c.is_active = true",
            pqxx::params{mock_user_id}
        );
        
        std::vector<crow::json::wvalue> cvs;
        for (auto row : r) {
            crow::json::wvalue cv;
            cv["id"] = row["id"].as<long long>();
            cv["title"] = row["title"].c_str();
            cvs.push_back(std::move(cv));
        }
        return crow::response(200, crow::json::wvalue(cvs));
    } catch (const std::exception &e) {
        return crow::response(500, e.what());
    }
}

crow::response applyToVacancy(const crow::request& req, const std::string& conn_str) {
    auto body = crow::json::load(req.body);
    if (!body) return crow::response(400, "Invalid JSON");

    try {
        pqxx::connection C(conn_str);
        pqxx::work W(C);

        long long vacancy_id = body["vacancy_id"].i();
        long long cv_id = body["cv_id"].i();

        // Проверяем, не откликался ли уже
        pqxx::result check = W.exec(
            "SELECT id FROM responses WHERE vacancy_id = $1 AND cv_id = $2",
            pqxx::params{vacancy_id, cv_id}
        );
        if (!check.empty()) {
            return crow::response(400, "Вы уже откликались на эту вакансию");
        }

        W.exec(
            "INSERT INTO responses (vacancy_id, cv_id, status) VALUES ($1, $2, 'pending')",
            pqxx::params{vacancy_id, cv_id}
        );

        W.commit();
        return crow::response(201, crow::json::wvalue({{"status", "success"}}));
    } catch (const std::exception &e) {
        return crow::response(500, e.what());
    }
}

crow::response getApplicants(const crow::request& req, const std::string& conn_str) {
    std::string role = getRoleFromHeader(req);
    if (role != "operator" && role != "employer" && role != "manager" && role != "owner") {
        return crow::response(403, "Forbidden");
    }

    try {
        pqxx::connection C(conn_str);
        pqxx::nontransaction N(C);
        
        pqxx::result r = N.exec(
            "SELECT a.id, a.first_name, a.last_name, c.title AS profession "
            "FROM applicants a "
            "LEFT JOIN cvs c ON a.id = c.applicant_id AND c.is_active = true"
        );
        
        std::vector<crow::json::wvalue> applicants;
        for (auto row : r) {
            crow::json::wvalue app;
            app["id"] = row["id"].as<long long>();
            app["first_name"] = row["first_name"].c_str();
            app["last_name"] = row["last_name"].c_str();
            app["profession"] = row["profession"].is_null() ? "" : row["profession"].c_str();
            applicants.push_back(std::move(app));
        }

        return crow::response(200, crow::json::wvalue(applicants));
    } catch (const std::exception &e) {
        return crow::response(500, e.what());
    }
}

int main() {
    crow::App<crow::CORSHandler> app;

    auto& cors = app.get_middleware<crow::CORSHandler>();
    cors.global()
        .headers("Origin", "Content-Type", "Accept", "Authorization")
        .methods("POST"_method, "GET"_method, "OPTIONS"_method)
        .origin("*"); // В продакшене тут будет конкретный домен

    // Укажи здесь свой пароль к БД PostgreSQL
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
        ([&conn_str](const crow::request& req) { return getVacancies(req, conn_str); });

    CROW_ROUTE(app, "/api/applicants").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getApplicants(req, conn_str); });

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

    CROW_ROUTE(app, "/api/apply").methods(crow::HTTPMethod::POST)
        ([&conn_str](const crow::request& req) { return applyToVacancy(req, conn_str); });

    CROW_ROUTE(app, "/api/my-cvs").methods(crow::HTTPMethod::GET)
        ([&conn_str](const crow::request& req) { return getMyCvs(req, conn_str); });

    std::cout << "Server starting on http://localhost:8080" << std::endl;
    app.port(8080).multithreaded().run();
    return 0;
}