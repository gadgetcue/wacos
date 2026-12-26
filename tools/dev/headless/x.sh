#!/bin/bash
# host: run a command inside the session (as wacos)
R=/home/user/build/rootfs
chroot $R /usr/bin/env -i PATH=/usr/bin:/bin su wacos -s /bin/bash -c "set -a; . /tmp/env; set +a; $*"
