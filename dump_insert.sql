-- 1. Добавляем сферы деятельности (Типы активностей)
INSERT INTO public.activity_types (name) VALUES 
('Разработка ПО'),
('Дизайн и интерфейсы'),
('Управление продуктом');

-- 2. Добавляем пользователей (работодатель, соискатель, оператор)
-- Пароли указаны в виде условных хэшей
INSERT INTO public.users (login, email, password_hash, role) VALUES 
('tech_corp', 'hr@techcorp.ru', 'hash12345', 'employer'),
('ivanov_dev', 'ivanov@mail.ru', 'hash67890', 'applicant'),
('anna_support', 'anna@workportal.ru', 'hash11111', 'operator');

-- 3. Добавляем работодателя (ссылаемся на id=1 из users, так как он добавлен первым)
INSERT INTO public.employers (user_id, company_name, address, phone, description) VALUES 
(1, 'TechCorp Solutions', 'г. Москва, ул. Алдеева, д. 10', '+79991234567', 'Крупная продуктовая IT-компания');

-- 4. Добавляем соискателя (ссылаемся на id=2)
INSERT INTO public.applicants (user_id, last_name, first_name, middle_name, phone, title_picture) VALUES 
(2, 'Иванов', 'Алексей', 'Петрович', '+79008887766', 'avatar_ivanov.png');

-- 5. Добавляем вакансии (ссылаемся на employer_id=1 и activity_type_id=1)
INSERT INTO public.vacancies (employer_id, activity_type_id, title, description, salary_min, salary_max, status) VALUES 
(1, 1, 'Senior Backend-разработчик', 'Ищем опытного Backend-разработчика со знанием PostgreSQL и микросервисной архитектуры.', 200000.00, 300000.00, 'active'),
(1, 1, 'Middle Frontend-разработчик', 'Требуется Frontend-разработчик на Flutter.', 120000.00, 180000.00, 'active');

-- 6. Добавляем резюме (ссылаемся на applicant_id=1 и activity_type_id=1)
INSERT INTO public.cvs (applicant_id, activity_type_id, title, description, is_active) VALUES 
(1, 1, 'Backend-разработчик (Go/Rust)', 'Опыт работы 4 года. Умею в Docker, CI/CD, оптимизацию SQL-запросов.', true);

-- 7. Создаем отклик соискателя на вакансию (ссылаемся на vacancy_id=1 и cv_id=1)
INSERT INTO public.applications (vacancy_id, cv_id, status) VALUES 
(1, 1, 'interview');

-- 8. Создаем сделку на основе отклика (ссылаемся на application_id=1 и operator_id=3)
INSERT INTO public.deals (application_id, operator_id, commission_amount, status) VALUES 
(1, 3, 15000.00, 'pending');