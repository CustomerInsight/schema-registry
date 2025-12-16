ARG SR_IMAGE=confluentinc/cp-schema-registry:8.1.1
FROM ${SR_IMAGE}

USER root
RUN microdnf -y install openssl \
 && microdnf clean all

COPY main.sh /usr/local/bin/main.sh
RUN chmod +x /usr/local/bin/main.sh

USER appuser
ENTRYPOINT ["/usr/local/bin/main.sh"]
CMD []
