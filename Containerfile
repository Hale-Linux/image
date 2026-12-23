# The same steps as tooling/colab/build-image.sh, for any machine with podman.
# Put the finished "make install" trees of the other repositories into parts/ first.
FROM quay.io/fedora/fedora-bootc:45
COPY . /ctx
RUN /ctx/build/10-packages.sh
RUN if [ -d /ctx/parts ]; then cp -a /ctx/parts/. /; fi \
 && /ctx/build/20-system.sh && /ctx/build/30-initramfs.sh && /ctx/build/40-finish.sh && rm -rf /ctx
LABEL containers.bootc=1 org.opencontainers.image.title=Hale
