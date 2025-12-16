# Schema Registry Wrapper
Heroku 등 다양한 환경에서 환경 변수를 통해 SSL 설정을 동적으로 처리할 수 있도록 Confluent Schema Registry 이미지를 래핑한 리포지토리

## 사전 요구 사항 (Prerequisites)

- Docker
- SSL 연결이 가능한 Kafka 클러스터 (호스트, 포트, 인증서 필요)

## 빌드 (Build)

Docker 이미지를 빌드합니다:

```bash
docker build -t schema-registry .
```

## 실행 (Run)

컨테이너를 실행하려면 Kafka 연결 정보와 SSL 인증서를 환경 변수로 제공해야 합니다.

### 환경 변수 (Environment Variables)

| 변수 | 설명 | 예시 |
|----------|-------------|---------|
| `KAFKA_URL` | `ssl://` 접두사가 포함된 Kafka 브로커 목록 (콤마로 구분). | `ssl://kafka-broker1:9092,ssl://kafka-broker2:9092` |
| `KAFKA_CLIENT_CERT` | 클라이언트 인증서 (PEM 형식) 내용. | `-----BEGIN CERTIFICATE-----\n...` |
| `KAFKA_CLIENT_CERT_FILE` | 클라이언트 인증서 파일 경로 (우선순위 높음). | `/secrets/client.crt` |
| `KAFKA_CLIENT_CERT_KEY` | 클라이언트 개인 키 (PEM 형식) 내용. | `-----BEGIN PRIVATE KEY-----\n...` |
| `KAFKA_CLIENT_CERT_KEY_FILE` | 클라이언트 개인 키 파일 경로 (우선순위 높음). | `/secrets/client.key` |
| `KAFKA_TRUSTED_CERT` | CA 인증서 (PEM 형식) 내용. | `-----BEGIN CERTIFICATE-----\n...` |
| `KAFKA_TRUSTED_CERT_FILE` | CA 인증서 파일 경로 (우선순위 높음). | `/secrets/ca.crt` |
| `PORT` | (선택) 리스닝 포트. 기본값: `8081`. | `8081` |

### 실행 예시 (Example Command)

인증서가 여러 줄로 되어 있으므로, `.env` 파일을 생성하여 실행하는 것을 권장합니다.

**컨테이너 실행:**
```bash
docker run -it --rm \
  --env-file .env \
  -p 8081:8081 \
  schema-registry
```