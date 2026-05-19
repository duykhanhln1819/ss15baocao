CREATE DATABASE MiniSocialNetworkDB;
USE MiniSocialNetworkDB;

CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    like_count INT DEFAULT 0,
    comment_count INT DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
);

CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE,

    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
);

CREATE TABLE likes (
    like_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(user_id, post_id),

    FOREIGN KEY (user_id)
    REFERENCES users(user_id),

    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE
);

CREATE TABLE friends (
    friendship_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    friend_id INT NOT NULL,
    status VARCHAR(20) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CHECK (status IN ('pending','accepted')),
    CHECK (user_id <> friend_id),

    FOREIGN KEY (user_id)
    REFERENCES users(user_id),

    FOREIGN KEY (friend_id)
    REFERENCES users(user_id)
);

CREATE UNIQUE INDEX unique_friendship
ON friends(
    (LEAST(user_id, friend_id)),
    (GREATEST(user_id, friend_id))
);

CREATE TABLE post_logs (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    deleted_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE posts
ADD FULLTEXT(content);

INSERT INTO users(username,password,email)
VALUES
('khanh','123456','khanh@gmail.com'),
('an','123456','an@gmail.com'),
('minh','123456','minh@gmail.com'),
('hoa','123456','hoa@gmail.com');

INSERT INTO posts(user_id,content)
VALUES
(1,'Hello everyone'),
(2,'Learning MySQL Trigger'),
(3,'Database design practice');

INSERT INTO comments(post_id,user_id,content)
VALUES
(1,2,'Nice post'),
(1,3,'Good job'),
(2,1,'Interesting');

INSERT INTO likes(user_id,post_id)
VALUES
(1,2),
(2,1),
(3,1);

INSERT INTO friends(user_id,friend_id,status)
VALUES
(1,2,'pending'),
(3,4,'accepted');

USE MiniSocialNetworkDB;

-- f1
DELIMITER $$

CREATE PROCEDURE register_user(

IN p_username VARCHAR(50),
IN p_password VARCHAR(255),
IN p_email VARCHAR(100)
)
BEGIN
INSERT INTO users(username,password,email)
VALUES(
    p_username,
    p_password,
    p_email
);
END $$
DELIMITER ;

CALL register_user(
'long1',
'123456',	
'long@gmail.com'
);

-- f2

DELIMITER $$

CREATE PROCEDURE create_post(
IN p_user_id INT,
IN p_content TEXT
)

BEGIN

INSERT INTO posts(
user_id,
content
)

VALUES(
p_user_id,
p_content
);

END $$

DELIMITER ;

CALL create_post(

1,
'Hello everyone'

);

-- f3

ALTER TABLE likes
ADD CONSTRAINT unique_like
UNIQUE(user_id,post_id);
-- like
DELIMITER $$

CREATE TRIGGER trg_like_insert

AFTER INSERT
ON likes

FOR EACH ROW

BEGIN

UPDATE posts

SET like_count=like_count+1

WHERE post_id=NEW.post_id;

END $$

DELIMITER ;
-- unlike
DELIMITER $$

CREATE TRIGGER trg_like_delete

AFTER DELETE
ON likes

FOR EACH ROW

BEGIN

UPDATE posts

SET like_count=like_count-1

WHERE post_id=OLD.post_id;

END $$

DELIMITER ;
-- test
INSERT INTO likes(
user_id,
post_id
)
VALUES(
2,
1
);

DELETE FROM likes
WHERE user_id=2
AND post_id=1;

SELECT
post_id,
like_count
FROM posts
WHERE post_id=1;

-- f5

CREATE UNIQUE INDEX unique_friendship

ON friends(

(LEAST(user_id,friend_id)),
(GREATEST(user_id,friend_id))

);

ALTER TABLE friends

ADD CONSTRAINT chk_self_friend

CHECK(
user_id<>friend_id
);

DELIMITER $$

CREATE PROCEDURE send_friend_request(

IN p_user_id INT,
IN p_friend_id INT

)

BEGIN

INSERT INTO friends(

user_id,
friend_id,
status

)

VALUES(

p_user_id,
p_friend_id,
'pending'

);

END $$

DELIMITER ;

CALL send_friend_request(
1,
2
);

CALL send_friend_request(
1,
1
);

CALL send_friend_request(
2,
1
);

-- f5

DELIMITER $$

CREATE PROCEDURE accept_friend(

IN p_user_id INT,
IN p_friend_id INT

)

BEGIN

UPDATE friends

SET status='accepted'

WHERE user_id=p_user_id
AND friend_id=p_friend_id;

END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE cancel_friend(

IN p_user_id INT,
IN p_friend_id INT

)

BEGIN

DELETE FROM friends

WHERE user_id=p_user_id
AND friend_id=p_friend_id;

END $$

DELIMITER ;

-- TEST ACCEPT
CALL accept_friend(
1,
2
);
-- Check
SELECT *
FROM friends;

-- TEST CANCEL

CALL cancel_friend(
1,
2
);
-- Check
SELECT *
FROM friends;

-- f6

CREATE VIEW user_profile AS

SELECT

u.user_id,
u.username,
u.email,

COUNT(DISTINCT p.post_id) AS total_posts

FROM users u

LEFT JOIN posts p
ON u.user_id=p.user_id

GROUP BY
u.user_id,
u.username,
u.email;
-- test 
SELECT *
FROM user_profile;

-- f7

ALTER TABLE posts
ADD FULLTEXT(content);

SELECT *

FROM posts

WHERE MATCH(content)
AGAINST('mysql');

INSERT INTO posts(
user_id,
content
)

VALUES(
1,
'Learning MySQL Trigger'
);

SELECT *

FROM posts

WHERE MATCH(content)
AGAINST('mysql');

-- f8

CREATE VIEW user_statistics AS

SELECT

u.user_id,
u.username,

COUNT(DISTINCT p.post_id)
AS total_posts,

COALESCE(
SUM(p.like_count),0
)

AS total_likes,

COALESCE(
SUM(p.comment_count),0
)

AS total_comments

FROM users u

LEFT JOIN posts p
ON u.user_id=p.user_id

GROUP BY
u.user_id,
u.username;

DELIMITER $$

CREATE PROCEDURE report_user_activity(

IN p_user_id INT

)

BEGIN

SELECT *

FROM user_statistics

WHERE user_id=p_user_id;

END $$

DELIMITER ;

-- test

CALL report_user_activity(
1
);

-- f9

DELIMITER $$

CREATE PROCEDURE suggest_friends(

IN p_user_id INT

)

BEGIN

WITH accepted_friends AS(

SELECT friend_id

FROM friends

WHERE user_id=p_user_id
AND status='accepted'

),

mutual_friends AS(

SELECT f.friend_id

FROM friends f

JOIN accepted_friends af

ON f.user_id=af.friend_id

WHERE f.status='accepted'

)

SELECT DISTINCT

u.user_id,
u.username

FROM users u

JOIN mutual_friends mf
ON u.user_id=mf.friend_id

WHERE u.user_id<>p_user_id;

END $$

DELIMITER ;

-- test 

INSERT INTO friends
(user_id,friend_id,status)

VALUES
(1,2,'accepted'),
(2,3,'accepted');

CALL suggest_friends(
1
);

-- f10

ALTER TABLE comments
ADD CONSTRAINT fk_comment_post
FOREIGN KEY(post_id)
REFERENCES posts(post_id)
ON DELETE CASCADE;


ALTER TABLE likes
ADD CONSTRAINT fk_like_post
FOREIGN KEY(post_id)
REFERENCES posts(post_id)
ON DELETE CASCADE;

DELIMITER $$

CREATE PROCEDURE delete_post(

IN p_post_id INT

)

BEGIN

START TRANSACTION;

DELETE FROM posts
WHERE post_id=p_post_id;

COMMIT;

END $$

DELIMITER ;
-- test 
INSERT INTO posts(
user_id,
content
)

VALUES(
1,
'Delete me'
);

INSERT INTO comments(
post_id,
user_id,
content
)

VALUES(
4,
2,
'comment test'
);

INSERT INTO likes(
user_id,
post_id
)

VALUES(
2,
4
);

-- Delete Post
CALL delete_post(
4
);
SELECT *
FROM posts
WHERE post_id=4;
SELECT *
FROM comments
WHERE post_id=4;
SELECT *
FROM likes
WHERE post_id=4;

-- f11 

DELIMITER $$

CREATE PROCEDURE delete_user(

IN p_user_id INT

)

BEGIN

DECLARE EXIT HANDLER FOR SQLEXCEPTION

BEGIN

ROLLBACK;

END;

START TRANSACTION;

DELETE FROM likes
WHERE user_id=p_user_id;

DELETE FROM comments
WHERE user_id=p_user_id;

DELETE FROM friends
WHERE user_id=p_user_id
OR friend_id=p_user_id;

DELETE FROM posts
WHERE user_id=p_user_id;

DELETE FROM users
WHERE user_id=p_user_id;

COMMIT;

END $$

DELIMITER ;

-- test

SELECT *
FROM users
WHERE user_id=3;

SELECT *
FROM users
WHERE user_id=3;
SELECT *
FROM posts
WHERE user_id=3;
SELECT *
FROM comments
WHERE user_id=3;
SELECT *
FROM likes
WHERE user_id=3;
SELECT *
FROM friends
WHERE user_id=3
OR friend_id=3;




 




