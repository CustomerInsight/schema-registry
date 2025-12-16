#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Schema Registry Entrypoint
# =============================================================================

log(){ echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')] $*"; }

: "${KAFKA_URL:?ssl://host1:9096...}"

read_var_or_file() {
  local var_name="$1"
  local file_var_name="${1}_FILE"
  local val="${!var_name:-}"
  local file_val="${!file_var_name:-}"

  if [[ -n "$file_val" && -f "$file_val" ]]; then
    cat "$file_val"
  elif [[ -n "$val" ]]; then
    echo "$val"
  else
    echo ""
  fi
}

CLIENT_CERT=$(read_var_or_file "KAFKA_CLIENT_CERT")
CLIENT_KEY=$(read_var_or_file "KAFKA_CLIENT_CERT_KEY")
TRUSTED_CERT=$(read_var_or_file "KAFKA_TRUSTED_CERT")

if [[ -z "$CLIENT_CERT" ]]; then echo "Error: KAFKA_CLIENT_CERT or KAFKA_CLIENT_CERT_FILE must be set"; exit 1; fi
if [[ -z "$CLIENT_KEY" ]]; then echo "Error: KAFKA_CLIENT_CERT_KEY or KAFKA_CLIENT_CERT_KEY_FILE must be set"; exit 1; fi
if [[ -z "$TRUSTED_CERT" ]]; then echo "Error: KAFKA_TRUSTED_CERT or KAFKA_TRUSTED_CERT_FILE must be set"; exit 1; fi

: "${PORT:=8081}"

# Schema Registry 관련 기본값
: "${SCHEMA_REGISTRY_HOST_NAME:=schema-registry}"
: "${SCHEMA_REGISTRY_COMPATIBILITY_LEVEL:=BACKWARD}"

# -----------------------------------------------------------------------------
# SSL 파일 생성
# -----------------------------------------------------------------------------
tmpdir="/tmp"
# printf를 사용하여 줄바꿈 보존
printf "%s" "$CLIENT_CERT"  > "${tmpdir}/chain.pem"
printf "%s" "$CLIENT_KEY"   > "${tmpdir}/key.pem"
printf "%s" "$TRUSTED_CERT" > "${tmpdir}/ca.pem"

# PKCS12 생성을 위한 임시 비밀번호
export SSL_KEY_PASSWORD="$(openssl rand -base64 32)"

# Client Cert + Key -> PKCS12 Keystore 변환
openssl pkcs12 -export -name client \
  -inkey "${tmpdir}/key.pem" \
  -in "${tmpdir}/chain.pem" \
  -out "${tmpdir}/keystore.p12" \
  -passout env:SSL_KEY_PASSWORD \
  -passin env:SSL_KEY_PASSWORD || true

# -----------------------------------------------------------------------------
# Bootstrap URL 정제
# -----------------------------------------------------------------------------
BOOTSTRAP_SERVERS="$(echo "$KAFKA_URL" | sed -E 's#(^|,)[A-Za-z0-9+._-]+://#\1#g; s/[[:space:]]//g')"

# -----------------------------------------------------------------------------
# Schema Registry 환경변수 매핑
# -----------------------------------------------------------------------------

# 리스너 설정
export SCHEMA_REGISTRY_LISTENERS="http://0.0.0.0:${PORT}"
export SCHEMA_REGISTRY_HOST_NAME
export SCHEMA_REGISTRY_COMPATIBILITY_LEVEL

# Kafka Store 연결 설정
export SCHEMA_REGISTRY_KAFKASTORE_BOOTSTRAP_SERVERS="$BOOTSTRAP_SERVERS"
export SCHEMA_REGISTRY_KAFKASTORE_SECURITY_PROTOCOL="SSL"

# Keystore (PKCS12)
export SCHEMA_REGISTRY_KAFKASTORE_SSL_KEYSTORE_TYPE="PKCS12"
export SCHEMA_REGISTRY_KAFKASTORE_SSL_KEYSTORE_LOCATION="${tmpdir}/keystore.p12"
export SCHEMA_REGISTRY_KAFKASTORE_SSL_KEYSTORE_PASSWORD="${SSL_KEY_PASSWORD}"
export SCHEMA_REGISTRY_KAFKASTORE_SSL_KEY_PASSWORD="${SSL_KEY_PASSWORD}"

# Truststore (PEM)
export SCHEMA_REGISTRY_KAFKASTORE_SSL_TRUSTSTORE_TYPE="PEM"
export SCHEMA_REGISTRY_KAFKASTORE_SSL_TRUSTSTORE_LOCATION="${tmpdir}/ca.pem"

# Endpoint Identification
export SCHEMA_REGISTRY_KAFKASTORE_SSL_ENDPOINT_IDENTIFICATION_ALGORITHM=""

# 내부 토픽 이름
export SCHEMA_REGISTRY_KAFKASTORE_TOPIC="${SCHEMA_REGISTRY_KAFKASTORE_TOPIC:-_schemas}"
# 관리형 Kafka(Heroku) 권한 문제로 토픽 설정 검증(AlterConfig) 스킵
export SCHEMA_REGISTRY_KAFKASTORE_TOPIC_SKIP_VALIDATION="true"

# -----------------------------------------------------------------------------
# 실행
# -----------------------------------------------------------------------------
log "Starting Schema Registry worker..."
log "Kafka Bootstrap: $SCHEMA_REGISTRY_KAFKASTORE_BOOTSTRAP_SERVERS"
log "SSL Dir: $tmpdir"

exec /etc/confluent/docker/run