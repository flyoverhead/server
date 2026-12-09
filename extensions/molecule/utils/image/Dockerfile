ARG BASE_IMAGE=debian:trixie
FROM ${BASE_IMAGE}

ENV container=docker
ENV DEBIAN_FRONTEND=noninteractive

# polkitd is baked in: installed mid-boot, dbus never picks it up and firewalld times out
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates \
       dbus \
       iproute2 \
       openssh-server \
       polkitd \
       python3 \
       sudo \
       systemd \
       systemd-sysv \
    && rm -rf /var/lib/apt/lists/* \
    && echo 'root:test-root-pw' | chpasswd \
    && printf 'PermitRootLogin yes\nPasswordAuthentication yes\n' > /etc/ssh/sshd_config.d/99-molecule.conf \
    && systemctl enable ssh

# Indexes by checksum path: a mirror mid-sync otherwise fails apt-get update with a size mismatch.
RUN echo 'Acquire::By-Hash "force";' > /etc/apt/apt.conf.d/99by-hash

# Privileged containers share the kernel: on stop, systemd-binfmt unregisters the host's handlers.
RUN systemctl mask systemd-binfmt.service proc-sys-fs-binfmt_misc.automount proc-sys-fs-binfmt_misc.mount

COPY entrypoint.sh /usr/local/sbin/entrypoint.sh

STOPSIGNAL SIGRTMIN+3

CMD ["/usr/local/sbin/entrypoint.sh"]
