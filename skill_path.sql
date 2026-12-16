-- SKILLPATH
create database if not exists skillpath_db;
use skillpath_db;

-- Tables
create table if not exists Department (
Department_ID int primary key,
Department_Name varchar(80) not null unique
);

create table if not exists Learner (
Learner_ID int auto_increment primary key,
Learner_Name varchar(100) not null,
Email varchar(120) not null unique,
Registration_Date date not null,
Department_ID int not null,
constraint fk_learner_department
foreign key (Department_ID) references Department(Department_ID)
);

create table if not exists Skill (
Skill_ID int primary key,
Skill_Name varchar(100) not null unique
);

create table if not exists Learner_Skill (
Learner_ID int not null,
Skill_ID int not null,
Current_Level int not null,
Target_Level int not null,
primary key (Learner_ID, Skill_ID),
foreign key (Learner_ID) references Learner(Learner_ID),
foreign key (Skill_ID) references Skill(Skill_ID),
check (Current_Level between 0 and 5),
check (Target_Level between 0 and 5),
check (Target_Level >= Current_Level)
);

create table if not exists Course (
Course_ID int primary key,
Course_Name varchar(120) not null,
Description varchar(255)
);

create table if not exists Course_Skill (
Course_ID int not null,
Skill_ID int not null,
primary key (Course_ID, Skill_ID),
foreign key (Course_ID) references Course(Course_ID),
foreign key (Skill_ID) references Skill(Skill_ID)
);

create table if not exists Learning_Material (
Material_ID int primary key,
Course_ID int not null,
Material_Title varchar(150) not null,
Material_Type varchar(40),
foreign key (Course_ID) references Course(Course_ID)
);

create table if not exists Quiz (
Quiz_ID int primary key,
Material_ID int not null,
Quiz_Title varchar(150) not null,
Total_Marks decimal(7,2) not null,
foreign key (Material_ID) references Learning_Material(Material_ID),
check (Total_Marks > 0)
);

create table if not exists Question (
Question_ID int primary key,
Quiz_ID int not null,
Question_Text varchar(500) not null,
foreign key (Quiz_ID) references Quiz(Quiz_ID)
);

create table if not exists `Option` (
Option_ID int primary key,
Question_ID int not null,
Option_Text varchar(255) not null,
Is_Correct boolean not null default FALSE,
foreign key (Question_ID) references Question(Question_ID)
);

create table if not exists Quiz_Attempt (
Attempt_ID int auto_increment primary key,
Learner_ID int not null,
Quiz_ID int not null,
Score decimal(7,2) not null,
Attempt_Date datetime not null default current_timestamp,
foreign key (Learner_ID) references Learner(Learner_ID),
foreign key (Quiz_ID) references Quiz(Quiz_ID)
);

create table if not exists Recommendation (
Recommendation_ID int auto_increment primary key,
Learner_ID int not null,
Course_ID int not null,
Recommendation_Date date not null,
Status varchar(30) not null default 'Suggested',
foreign key (Learner_ID) references Learner(Learner_ID),
foreign key (Course_ID) references Course(Course_ID)
);

-- data
insert ignore into Department values
(1, 'Computer Science'), (2, 'Information Technology');

insert ignore into Learner
(Learner_ID, Learner_Name, Email, Registration_Date, Department_ID) values
(1, 'Aarav Sharma', 'aarav@example.com', '2026-08-01', 1),
(2, 'Meera Kapoor', 'meera@example.com', '2026-08-02', 1),
(3, 'Kabir Singh', 'kabir@example.com', '2026-08-03', 2);

insert ignore into Skill values
(1, 'Python'), (2, 'SQL'), (3, 'Data Analysis');

insert ignore into Learner_Skill values
(1, 1, 2, 5), (1, 2, 3, 4), (2, 1, 1, 4),
(2, 3, 2, 5), (3, 2, 2, 4);

insert ignore into Course values
(101, 'Python Foundations', 'Build programming fundamentals using Python.'),
(102, 'SQL for Beginners', 'Learn relational databases and SQL queries.'),
(103, 'Data Analysis Essentials', 'Learn data preparation and analysis.');

insert ignore into Course_Skill values
(101, 1), (102, 2), (103, 3);

insert ignore into Learning_Material values
(201, 101, 'Python Basics', 'Video'),
(202, 102, 'SQL Fundamentals', 'PDF'),
(203, 103, 'Introduction to Data Analysis', 'Video');

insert ignore into Quiz values
(301, 201, 'Python Basics Quiz', 20.00),
(302, 202, 'SQL Fundamentals Quiz', 25.00),
(303, 203, 'Data Analysis Quiz', 30.00);

insert ignore into Question values
(401, 301, 'Which keyword defines a function in Python?'),
(402, 302, 'Which SQL command retrieves data?'),
(403, 303, 'Which measure represents the arithmetic average?');

insert ignore into `Option` values
(501, 401, 'def', TRUE), (502, 401, 'func', FALSE),
(503, 402, 'SELECT', TRUE), (504, 402, 'UPDATE', FALSE),
(505, 403, 'Mean', TRUE), (506, 403, 'Mode', FALSE);

insert ignore into Quiz_Attempt
(Attempt_ID, Learner_ID, Quiz_ID, Score, Attempt_Date) values
(1, 1, 301, 16.00, '2026-10-01 10:00:00'),
(2, 2, 301, 12.00, '2026-10-02 11:00:00'),
(3, 1, 302, 20.00, '2026-10-03 12:00:00');

insert ignore into Recommendation
(Recommendation_ID, Learner_ID, Course_ID, Recommendation_Date, Status) values
(1, 1, 101, '2026-10-04', 'Suggested');

-- Removing Old Programs
drop trigger if exists trg_validate_learner_skill;
drop trigger if exists trg_validate_quiz_attempt;
drop procedure if exists cursor_skill_gap_report;
drop procedure if exists cursor_quiz_performance;
drop procedure if exists sp_add_learner;
drop procedure if exists sp_generate_recommendation;
drop function if exists fn_calculate_skill_gap;
drop function if exists fn_calculate_quiz_percentage;

DELIMITER $$
-- FUNCTION 1: Calculate a learner's gap for one skill
create function fn_calculate_skill_gap(
p_learner_id int,
p_skill_id int
)
returns int
reads sql DATA
begin
declare v_gap int default null;
declare continue HANDLER for not FOUND set v_gap = null;

select Target_Level - Current_Level
into v_gap
from Learner_Skill
where Learner_ID = p_learner_id
and Skill_ID = p_skill_id;

return v_gap;
END$$


-- FUNCTION 2: Calculate quiz percentage
create function fn_calculate_quiz_percentage(
p_score decimal(7,2),
p_total_marks decimal(7,2)
)
returns decimal(6,2)
DETERMINISTIC
begin
if p_score is null or p_total_marks is null
or p_total_marks <= 0 or p_score < 0
or p_score > p_total_marks then
return null;
end if;

return ROUND((p_score / p_total_marks) * 100, 2);
END$$


-- PROCEDURE 1: Add a learner with transaction and error handler
create procedure sp_add_learner(
in p_name varchar(100),
in p_email varchar(120),
in p_department_id int,
out p_message varchar(200)
)
begin
declare exit HANDLER for sqlexception
begin
rollback;
set p_message = 'Learner was not added. Check email and department details.';
end;

start transaction;

if p_name is null or TRIM(p_name) = ''
or p_email is null or TRIM(p_email) = '' then
signal sqlstate '45000'
set MESSAGE_TEXT = 'Learner name and email are required';
end if;

insert into Learner
(Learner_Name, Email, Registration_Date, Department_ID)
values
(TRIM(p_name), TRIM(p_email), current_date(), p_department_id);

commit;
set p_message = 'Learner added successfully.';
END$$


-- PROCEDURE 2: Recommend a course for the learner's largest gap
create procedure sp_generate_recommendation(
in p_learner_id int,
out p_message varchar(200)
)
begin
declare v_course_id int default null;
declare v_gap int default null;
declare v_found int default 1;

declare continue HANDLER for not FOUND set v_found = 0;
declare exit HANDLER for sqlexception
begin
set p_message = 'Recommendation could not be generated.';
end;

select cs.Course_ID, (ls.Target_Level - ls.Current_Level)
into v_course_id, v_gap
from Learner_Skill ls
join Course_Skill cs on cs.Skill_ID = ls.Skill_ID
where ls.Learner_ID = p_learner_id
and ls.Target_Level > ls.Current_Level
order by (ls.Target_Level - ls.Current_Level) desc, cs.Course_ID
limit 1;

if v_found = 0 or v_course_id is null then
set p_message = 'No skill gap or matching course was found.';
else
insert into Recommendation
(Learner_ID, Course_ID, Recommendation_Date, Status)
select p_learner_id, v_course_id, current_date(), 'Suggested'
where not exists (
select 1 from Recommendation
where Learner_ID = p_learner_id
and Course_ID = v_course_id
and Status = 'Suggested'
);

set p_message = CONCAT(
'Recommendation processed. Course ID: ', v_course_id,
'; skill gap: ', v_gap
);
end if;
END$$


-- CURSOR 1: Process learner skill gaps one row at a time
create procedure cursor_skill_gap_report()
begin
declare v_done int default 0;
declare v_learner_id int;
declare v_learner_name varchar(100);
declare v_skill_name varchar(100);
declare v_current int;
declare v_target int;
declare v_gap int;

declare cur_gap cursor for
select l.Learner_ID, l.Learner_Name, s.Skill_Name,
ls.Current_Level, ls.Target_Level,
(ls.Target_Level - ls.Current_Level)
from Learner l
join Learner_Skill ls on ls.Learner_ID = l.Learner_ID
join Skill s on s.Skill_ID = ls.Skill_ID
order by l.Learner_ID, s.Skill_Name;

declare continue HANDLER for not FOUND set v_done = 1;
declare exit HANDLER for sqlexception
begin
drop TEMPORARY table if exists tmp_skill_gap_report;
resignal;
end;

drop TEMPORARY table if exists tmp_skill_gap_report;
create TEMPORARY table tmp_skill_gap_report (
Learner_ID int,
Learner_Name varchar(100),
Skill_Name varchar(100),
Current_Level int,
Target_Level int,
Competency_Gap int
);

open cur_gap;
gap_loop: loop
fetch cur_gap into v_learner_id, v_learner_name, v_skill_name,
v_current, v_target, v_gap;
if v_done = 1 then
LEAVE gap_loop;
end if;

insert into tmp_skill_gap_report
values (v_learner_id, v_learner_name, v_skill_name,
v_current, v_target, v_gap);
end loop;
close cur_gap;

select * from tmp_skill_gap_report
order by Learner_ID, Skill_Name;
END$$


-- CURSOR 2: Process quiz attempts and calculate percentages
create procedure cursor_quiz_performance()
begin
declare v_done int default 0;
declare v_attempt_id int;
declare v_learner_name varchar(100);
declare v_quiz_title varchar(150);
declare v_score decimal(7,2);
declare v_total decimal(7,2);
declare v_percentage decimal(6,2);

declare cur_attempt cursor for
select qa.Attempt_ID, l.Learner_Name, q.Quiz_Title,
qa.Score, q.Total_Marks
from Quiz_Attempt qa
join Learner l on l.Learner_ID = qa.Learner_ID
join Quiz q on q.Quiz_ID = qa.Quiz_ID
order by qa.Attempt_ID;

declare continue HANDLER for not FOUND set v_done = 1;
declare exit HANDLER for sqlexception
begin
drop TEMPORARY table if exists tmp_quiz_performance;
resignal;
end;

drop TEMPORARY table if exists tmp_quiz_performance;
create TEMPORARY table tmp_quiz_performance (
Attempt_ID int,
Learner_Name varchar(100),
Quiz_Title varchar(150),
Score decimal(7,2),
Total_Marks decimal(7,2),
Percentage decimal(6,2)
);

open cur_attempt;
attempt_loop: loop
fetch cur_attempt into v_attempt_id, v_learner_name, v_quiz_title,
v_score, v_total;
if v_done = 1 then
LEAVE attempt_loop;
end if;

set v_percentage =
fn_calculate_quiz_percentage(v_score, v_total);

insert into tmp_quiz_performance
values (v_attempt_id, v_learner_name, v_quiz_title,
v_score, v_total, v_percentage);
end loop;
close cur_attempt;

select * from tmp_quiz_performance order by Attempt_ID;
END$$


-- TRIGGER 1: Validate learner skill levels before insertion
create trigger trg_validate_learner_skill
before insert on Learner_Skill
for each row
begin
if NEW.Current_Level < 0 or NEW.Current_Level > 5
or NEW.Target_Level < 0 or NEW.Target_Level > 5 then
signal sqlstate '45000'
set MESSAGE_TEXT = 'Skill levels must be between 0 and 5';
end if;

if NEW.Target_Level < NEW.Current_Level then
signal sqlstate '45000'
set MESSAGE_TEXT = 'Target level cannot be below current level';
end if;
END$$


-- TRIGGER 2: Validate quiz score before inserting an attempt
create trigger trg_validate_quiz_attempt
before insert on Quiz_Attempt
for each row
begin
declare v_total_marks decimal(7,2);

select Total_Marks
into v_total_marks
from Quiz
where Quiz_ID = NEW.Quiz_ID;

if NEW.Score < 0 or NEW.Score > v_total_marks then
signal sqlstate '45000'
set MESSAGE_TEXT = 'Quiz score must be between 0 and total marks';
end if;
END$$

DELIMITER ;

-- Function calls
select fn_calculate_skill_gap(1, 1) as Python_Skill_Gap;
select fn_calculate_quiz_percentage(16, 20) as Quiz_Percentage;

-- Procedure calls
set @add_message = '';
call sp_add_learner('Ishita Verma', 'ishita@example.com', 1, @add_message);
select @add_message as Add_Learner_Result;

set @recommend_message = '';
call sp_generate_recommendation(2, @recommend_message);
select @recommend_message as Recommendation_Result;

-- Cursor calls
call cursor_skill_gap_report();
call cursor_quiz_performance();

-- Trigger demonstration
insert into Quiz_Attempt (Learner_ID, Quiz_ID, Score)
values (3, 302, 18.00);

-- Trigger negative test (uncomment to see SQLSTATE 45000 error)
-- INSERT INTO Learner_Skill (Learner_ID, Skill_ID, Current_Level, Target_Level)
-- VALUES (3, 1, 4, 2);

-- Trigger negative test for score exceeding total marks (uncomment to test)
-- INSERT INTO Quiz_Attempt (Learner_ID, Quiz_ID, Score)
-- VALUES (3, 302, 40.00);

-- Final verification queries
select * from Learner order by Learner_ID;
select * from Recommendation order by Recommendation_ID;
select * from Quiz_Attempt order by Attempt_ID;