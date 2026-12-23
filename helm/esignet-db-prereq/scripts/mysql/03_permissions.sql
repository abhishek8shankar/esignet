-- From 2.1.0 eSignet runs its own DDL, so the user gets all rights on this database only.
GRANT ALL PRIVILEGES ON `{{DB_NAME_PATTERN}}`.* TO '{{DB_USER}}'@'%';
