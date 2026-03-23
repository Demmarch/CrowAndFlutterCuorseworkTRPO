--
-- PostgreSQL database dump
--

-- Dumped from database version 17.5
-- Dumped by pg_dump version 17.5

-- Started on 2026-03-04 10:08:16

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 4 (class 2615 OID 2200)
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA public;


--
-- TOC entry 4892 (class 0 OID 0)
-- Dependencies: 4
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA public IS 'standard public schema';


--
-- TOC entry 867 (class 1247 OID 65564)
-- Name: application_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.application_status AS ENUM (
    'applied',
    'review',
    'interview',
    'offer',
    'rejected'
);


--
-- TOC entry 870 (class 1247 OID 65576)
-- Name: payment_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.payment_status AS ENUM (
    'pending',
    'paid',
    'cancelled'
);


--
-- TOC entry 861 (class 1247 OID 65538)
-- Name: user_role; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.user_role AS ENUM (
    'owner',
    'manager',
    'operator',
    'accountant',
    'admin',
    'employer',
    'applicant'
);


--
-- TOC entry 864 (class 1247 OID 65554)
-- Name: vacancy_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.vacancy_status AS ENUM (
    'draft',
    'active',
    'closed',
    'archived'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 218 (class 1259 OID 65724)
-- Name: activity_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activity_types (
    id bigint NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 4893 (class 0 OID 0)
-- Dependencies: 218
-- Name: TABLE activity_types; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.activity_types IS 'Типы активностей (тот самый справочник из требований самого варианта)';


--
-- TOC entry 217 (class 1259 OID 65723)
-- Name: activity_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.activity_types ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.activity_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 220 (class 1259 OID 65735)
-- Name: applicants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.applicants (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    last_name text NOT NULL,
    first_name text NOT NULL,
    middle_name text,
    phone text,
    title_picture text
);


--
-- TOC entry 4894 (class 0 OID 0)
-- Dependencies: 220
-- Name: TABLE applicants; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.applicants IS 'Соискатели';


--
-- TOC entry 219 (class 1259 OID 65734)
-- Name: applicants_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.applicants ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.applicants_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 222 (class 1259 OID 65745)
-- Name: applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.applications (
    id bigint NOT NULL,
    vacancy_id bigint NOT NULL,
    cv_id bigint NOT NULL,
    status public.application_status DEFAULT 'applied'::public.application_status NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 4895 (class 0 OID 0)
-- Dependencies: 222
-- Name: TABLE applications; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.applications IS 'Отклики';


--
-- TOC entry 221 (class 1259 OID 65744)
-- Name: applications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.applications ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.applications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 224 (class 1259 OID 65756)
-- Name: cvs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cvs (
    id bigint NOT NULL,
    applicant_id bigint NOT NULL,
    activity_type_id bigint,
    title text NOT NULL,
    description text,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 4896 (class 0 OID 0)
-- Dependencies: 224
-- Name: TABLE cvs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.cvs IS 'Резюме соискателей';


--
-- TOC entry 223 (class 1259 OID 65755)
-- Name: cvs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.cvs ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.cvs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 226 (class 1259 OID 65766)
-- Name: deals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deals (
    id bigint NOT NULL,
    application_id bigint NOT NULL,
    operator_id bigint,
    commission_amount numeric(15,2) NOT NULL,
    deal_date timestamp with time zone DEFAULT now(),
    status public.payment_status DEFAULT 'pending'::public.payment_status NOT NULL,
    payment_date timestamp with time zone
);


--
-- TOC entry 4897 (class 0 OID 0)
-- Dependencies: 226
-- Name: TABLE deals; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.deals IS 'Сделки';


--
-- TOC entry 225 (class 1259 OID 65765)
-- Name: deals_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.deals ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.deals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 228 (class 1259 OID 65774)
-- Name: employers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.employers (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    company_name text NOT NULL,
    address text,
    phone text,
    description text
);


--
-- TOC entry 4898 (class 0 OID 0)
-- Dependencies: 228
-- Name: TABLE employers; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.employers IS 'Работодатели';


--
-- TOC entry 227 (class 1259 OID 65773)
-- Name: employers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.employers ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.employers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 230 (class 1259 OID 65784)
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    login text NOT NULL,
    email text NOT NULL,
    password_hash text NOT NULL,
    role public.user_role NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 4899 (class 0 OID 0)
-- Dependencies: 230
-- Name: TABLE users; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.users IS 'Пользователи';


--
-- TOC entry 229 (class 1259 OID 65783)
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.users ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 232 (class 1259 OID 65797)
-- Name: vacancies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vacancies (
    id bigint NOT NULL,
    employer_id bigint NOT NULL,
    activity_type_id bigint,
    title text NOT NULL,
    description text,
    salary_min numeric(15,2),
    salary_max numeric(15,2),
    status public.vacancy_status DEFAULT 'draft'::public.vacancy_status NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- TOC entry 4900 (class 0 OID 0)
-- Dependencies: 232
-- Name: TABLE vacancies; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.vacancies IS 'Вакансии';


--
-- TOC entry 231 (class 1259 OID 65796)
-- Name: vacancies_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.vacancies ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.vacancies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 4701 (class 2606 OID 65733)
-- Name: activity_types activity_types_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_types
    ADD CONSTRAINT activity_types_name_key UNIQUE (name);


--
-- TOC entry 4703 (class 2606 OID 65731)
-- Name: activity_types activity_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_types
    ADD CONSTRAINT activity_types_pkey PRIMARY KEY (id);


--
-- TOC entry 4705 (class 2606 OID 65741)
-- Name: applicants applicants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applicants
    ADD CONSTRAINT applicants_pkey PRIMARY KEY (id);


--
-- TOC entry 4707 (class 2606 OID 65743)
-- Name: applicants applicants_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applicants
    ADD CONSTRAINT applicants_user_id_key UNIQUE (user_id);


--
-- TOC entry 4709 (class 2606 OID 65752)
-- Name: applications applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applications
    ADD CONSTRAINT applications_pkey PRIMARY KEY (id);


--
-- TOC entry 4711 (class 2606 OID 65754)
-- Name: applications applications_vacancy_id_cv_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applications
    ADD CONSTRAINT applications_vacancy_id_cv_id_key UNIQUE (vacancy_id, cv_id);


--
-- TOC entry 4715 (class 2606 OID 65764)
-- Name: cvs cvs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cvs
    ADD CONSTRAINT cvs_pkey PRIMARY KEY (id);


--
-- TOC entry 4718 (class 2606 OID 65772)
-- Name: deals deals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT deals_pkey PRIMARY KEY (id);


--
-- TOC entry 4720 (class 2606 OID 65780)
-- Name: employers employers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employers
    ADD CONSTRAINT employers_pkey PRIMARY KEY (id);


--
-- TOC entry 4722 (class 2606 OID 65782)
-- Name: employers employers_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employers
    ADD CONSTRAINT employers_user_id_key UNIQUE (user_id);


--
-- TOC entry 4724 (class 2606 OID 65793)
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- TOC entry 4726 (class 2606 OID 65795)
-- Name: users users_login_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_login_key UNIQUE (login);


--
-- TOC entry 4728 (class 2606 OID 65791)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 4731 (class 2606 OID 65806)
-- Name: vacancies vacancies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vacancies
    ADD CONSTRAINT vacancies_pkey PRIMARY KEY (id);


--
-- TOC entry 4712 (class 1259 OID 65817)
-- Name: idx_applications_cv; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_applications_cv ON public.applications USING btree (cv_id);


--
-- TOC entry 4713 (class 1259 OID 65823)
-- Name: idx_applications_vacancy; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_applications_vacancy ON public.applications USING btree (vacancy_id);


--
-- TOC entry 4716 (class 1259 OID 65829)
-- Name: idx_cvs_activity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cvs_activity ON public.cvs USING btree (activity_type_id);


--
-- TOC entry 4729 (class 1259 OID 65855)
-- Name: idx_vacancies_activity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_vacancies_activity ON public.vacancies USING btree (activity_type_id);


--
-- TOC entry 4732 (class 2606 OID 65807)
-- Name: applicants applicants_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applicants
    ADD CONSTRAINT applicants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4733 (class 2606 OID 65812)
-- Name: applications applications_cv_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applications
    ADD CONSTRAINT applications_cv_id_fkey FOREIGN KEY (cv_id) REFERENCES public.cvs(id) ON DELETE CASCADE;


--
-- TOC entry 4734 (class 2606 OID 65818)
-- Name: applications applications_vacancy_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.applications
    ADD CONSTRAINT applications_vacancy_id_fkey FOREIGN KEY (vacancy_id) REFERENCES public.vacancies(id) ON DELETE CASCADE;


--
-- TOC entry 4735 (class 2606 OID 65824)
-- Name: cvs cvs_activity_type_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cvs
    ADD CONSTRAINT cvs_activity_type_id_fkey FOREIGN KEY (activity_type_id) REFERENCES public.activity_types(id) ON DELETE SET NULL;


--
-- TOC entry 4736 (class 2606 OID 65830)
-- Name: cvs cvs_applicant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cvs
    ADD CONSTRAINT cvs_applicant_id_fkey FOREIGN KEY (applicant_id) REFERENCES public.applicants(id) ON DELETE CASCADE;


--
-- TOC entry 4737 (class 2606 OID 65835)
-- Name: deals deals_application_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT deals_application_id_fkey FOREIGN KEY (application_id) REFERENCES public.applications(id) ON DELETE RESTRICT;


--
-- TOC entry 4738 (class 2606 OID 65840)
-- Name: deals deals_operator_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT deals_operator_id_fkey FOREIGN KEY (operator_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4739 (class 2606 OID 65845)
-- Name: employers employers_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employers
    ADD CONSTRAINT employers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4740 (class 2606 OID 65850)
-- Name: vacancies vacancies_activity_type_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vacancies
    ADD CONSTRAINT vacancies_activity_type_id_fkey FOREIGN KEY (activity_type_id) REFERENCES public.activity_types(id) ON DELETE SET NULL;


--
-- TOC entry 4741 (class 2606 OID 65856)
-- Name: vacancies vacancies_employer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vacancies
    ADD CONSTRAINT vacancies_employer_id_fkey FOREIGN KEY (employer_id) REFERENCES public.employers(id) ON DELETE CASCADE;


-- Completed on 2026-03-04 10:08:16

--
-- PostgreSQL database dump complete
--

