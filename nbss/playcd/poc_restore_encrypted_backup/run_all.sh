#!/bin/bash
./activate_encryption_key.sh || exit $?
./mount_db.sh
