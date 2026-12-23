-- Creates the application user. An existing user, and its password, is left as it is.
CREATE USER IF NOT EXISTS '{{DB_USER}}'@'%' IDENTIFIED BY '{{DB_PASSWORD}}';
