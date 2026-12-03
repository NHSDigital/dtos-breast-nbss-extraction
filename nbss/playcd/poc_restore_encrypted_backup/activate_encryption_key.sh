#!/usr/bin/expect
set f [open "secrets/key_user" r]
set key_user [gets $f]
close $f

set f [open "secrets/key_password" r]
set key_password [gets $f]
close $f

spawn docker compose exec iris iris session IRIS

expect "USER>"
send -- "zn \"%SYS\"\r"
expect "\%SYS>"

send -- "do ^EncryptionKey\r"
# 3) Database encryption
expect "Option? "
send -- "3\r"
# 1) Activate database encryption keys
expect "Option? "
send -- "1\r"
expect "Encryption key file? "
send -- "/run/secrets/key_file\r"
expect -exact {Username? [IRISOWNER] }
send -- "$key_user\r"
expect "Password? "
# IRIS doesn't echo the password, but turn output off temporarily just in case
log_user 0
send -- "$key_password\r"
log_user 1
expect {
    "Encryption key activated" {}
    timeout {
        puts stderr "Timed out waiting for encryption key activation"
        exit 1
    }
    eof {
        puts stderr "IRIS session ended before encryption key activation"
        exit 1
    }
}
expect "Option? "
# Ctrl-C
send -- "\003"
expect "Option? "
# Ctrl-C
send -- "\003"

expect "\%SYS>"
send -- "halt\r"

expect eof
