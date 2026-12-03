# POC: Restore encrypted IRIS backups

This spike aims to pragmatically mount an encrypted IRIS backup, activating its database keys from a key file, and allowing the tables to be read for further processing.

## What you'll need

You need an encrypted IRIS backup, its associated key file, and the username and password of an administrator within that key file.

### Generating an encrypted backup for demonstration purposes

You can generate all of these for demonstration purposes by registering a non-encrypted backup with IRIS, dismounting it, and encrypting it with a new key file you create. You can also encrypt an existing backup in this same way.

```yaml
# compose.yaml
    environment:
     - ISC_DATA_DIRECTORY=/durable
    volumes:
      - ./durable:/durable
```

Run the container once, and then gracefully stop it to create the file structure in `./durable`.

```bash
docker compose up
# ...wait for everything to boot...
# CTRL^C to stop.
```

At this point, you'll have a blank `USER` database in `./durable/mgr/user/IRIS.DAT`. You can replace this directory with [a cold backup of an existing database](https://github.com/NHSDigital/breast-screening-data/tree/main/demonstration_backups) if you wish to encrypt an existing database, or keep the blank one.

Now we'll generate the new keys and encrypt the database...

```bash
# Ensure the container is running...
docker compose up
# In another terminal...
docker compose exec iris iris session IRIS
```

```objectscript
zn "%SYS"
do ^EncryptionKey

1) Create new encryption key file
2) Manage existing encryption key file
3) Database encryption
4) Data element encryption for applications

Option? 1

Encryption key file? /durable/mgr/key_file
Use KMS? No => No
Key description? Demo
Username? [IRISOWNER] key_user
Password? key_password
Confirm password? key_password

Available cipher security levels:
1) 128-bit
2) 192-bit
3) 256-bit

Select: 3

Encryption key file created: /durable/mgr/key_file
Encryption key created: 9171407F-ED6C-11F1-9796-5627F9701916

Administrators:

     KEY_USER

This key is NOT activated.

1) Create new encryption key file
2) Manage existing encryption key file
3) Database encryption
4) Data element encryption for applications

Option? Option? 3

1) Activate database encryption keys
2) List activated database encryption keys
3) Deactivate database encryption key
4) Configure database encryption key startup options
5) Set default database encryption key
6) Set journal file encryption key
7) Modify encrypted status of existing database
8) List all databases and their encryption key
9) Modify encryption algorithm

Option? 1

Encryption key file? /durable/mgr/key_file
Username? [IRISOWNER] key_user
Password? key_password
Encryption key activated: 9171407F-ED6C-11F1-9796-5627F9701916

1) Activate database encryption keys
2) List activated database encryption keys
3) Deactivate database encryption key
4) Configure database encryption key startup options
5) Set default database encryption key
6) Set journal file encryption key
7) Modify encrypted status of existing database
8) List all databases and their encryption key
9) Modify encryption algorithm

Option? 7

If you select to encrypt or decrypt a database, it will be dismounted and
unavailable for the duration of the operation.
If you abort the operation, or the system crashes, you will need to restore
the database from backup.

1) /usr/irissys/mgr/enslib/
2) /durable/mgr/user/

Select directory: 2

Database is unencrypted
Encrypt database? No => Yes

1) 9171407F-ED6C-11F1-9796-5627F9701916

Select key for encryption: 1
Confirm encryption of /durable/mgr/user/
with Key ID 9171407F-ED6C-11F1-9796-5627F9701916 No => Yes

Starting encryption...
Database dismounted
Encryption completed
Database mounted

1) Activate database encryption keys
2) List activated database encryption keys
3) Deactivate database encryption key
4) Configure database encryption key startup options
5) Set default database encryption key
6) Set journal file encryption key
7) Modify encrypted status of existing database
8) List all databases and their encryption key
9) Modify encryption algorithm

Option? 8

Directory                                   Key ID
---------                                   ------
/durable/mgr/
/durable/mgr/irissecurity/
/usr/irissys/mgr/irislib/
/durable/mgr/iristemp/
/durable/mgr/irislocaldata/
/durable/mgr/irisaudit/
/usr/irissys/mgr/enslib/
/durable/mgr/irismetrics/
/durable/mgr/user/                          9171407F-ED6C-11F1-9796-5627F9701916
```

At this point you can exit the wizard (`CTRL^C`) and exit the terminal (`halt`).

The IRIS server itself is still running, so use the web console to inspect your database and make any changes you wish, before gracefully shutting down the server process (with `CTRL^C` or `docker compose stop`). Gracefully shutting down the server dismounts the database properly, otherwise you'll end up with a `iris.lck` file that can cause the backup to fail to mount again (or indeed fail to be encrypted in the first place if your existing backup had one).

The `USER` database, `./durable/mgr/user`, is now encrypted with the new key you created, which is stored in `./durable/mgr/key_file` with the administrator `key_user` and password `key_password`.

Copy the encrypted user database (the `user` directory), and the `key_file` some place safe, and then remove `./durable`. Revert any changes to `compose.yaml`.

### Once you have an encrypted backup and key file

Ensure the following directory structure:

```text
./
  encrypted_db_and_key/
    encrypted_db/       <- the database backup (e.g. ./durable/mgr/user)
      IRIS.DAT
    key_file            <- the database key file
  secrets/
    key_user            <- a text file containing the key file user (e.g. the string "key_user" and a trailing newline)
    key_password        <- a text file containing the key file user (e.g. the string "key_password" and a trailing newline)
  compose.yaml
```

## Running the spike to mount the database and activate its keys pragmatically

```bash
docker compose up
# In another terminal...
./run_all.sh
```

### What this does

- Activate the encryption keys from the key file
  - Read the key file administrator's username/password from `secrets`
  - Use `expect` to interactively activate the key via the IRIS terminal
- Restore the database
  - Use ObjectScript/the IRIS terminal to register the database as `NBSS_LIV_DAT`
  - Mount the database as read-only
  - Create a namespace with access to it (`NBSS_LIV`)

The database can then be inspected or read for further processing.

## Accessing the web console

Access the web console at: [http://localhost:52773/csp/sys/%25CSP.Portal.Home.zen](http://localhost:52773/csp/sys/%25CSP.Portal.Home.zen). Use the IRIS community edition default credentials (user: `_SYSTEM`, password: `SYS`).

## Accessing the terminal

```bash
docker compose exec iris iris session IRIS
# Exit the terminal by typing `halt`
```
