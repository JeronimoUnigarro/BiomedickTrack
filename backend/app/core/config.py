from functools import lru_cache
from typing import Annotated

from pydantic import AliasChoices, Field, field_validator, model_validator
from pydantic_settings import BaseSettings, NoDecode, SettingsConfigDict

INSECURE_JWT_SECRETS = {
    "change-me-in-production",
    "change-this-super-secret-key",
}
MIN_JWT_SECRET_LENGTH = 32


class Settings(BaseSettings):
    app_name: str = "BiomedicTrack API"
    api_prefix: str = "/api"
    # "development" (local / sustentacion) o "production" (servidor del hospital)
    environment: str = "development"
    debug: bool = Field(default=False, validation_alias=AliasChoices("APP_DEBUG", "DEBUG"))

    database_url: str = Field(
        default="mysql+pymysql://biomedic:biomedic@localhost:3306/biomedictrack"
    )
    # Ruta al certificado CA para conectarse a MySQL por SSL (obligatorio en Azure MySQL).
    # En Azure App Service (Linux): /etc/ssl/certs/ca-certificates.crt
    db_ssl_ca: str | None = None

    jwt_secret_key: str = Field(default="change-me-in-production")
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 480

    # Acepta JSON (["https://a","https://b"]) o lista separada por comas (https://a,https://b)
    cors_origins: Annotated[list[str], NoDecode] = [
        "http://localhost:5173",
        "http://127.0.0.1:5173",
        "http://localhost:3000",
        "http://127.0.0.1:3000",
    ]

    # Solo para desarrollo local sin SMTP. En produccion debe quedar vacio.
    dev_2fa_code: str | None = None
    two_factor_expire_minutes: int = 10
    frontend_url: str = "http://localhost:5173"
    recovery_token_ttl_minutes: int = 30
    smtp_host: str | None = None
    smtp_port: int = 587
    smtp_secure: bool = False
    smtp_user: str | None = None
    smtp_pass: str | None = None
    smtp_from: str | None = None

    # El planificador de alertas corre dentro del proceso de la API.
    # Si se ejecutan varios workers/instancias, activarlo solo en uno.
    enable_scheduler: bool = True
    # Documentacion interactiva (/docs, /redoc). Por defecto se oculta en produccion.
    enable_docs: bool | None = None

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    @field_validator("cors_origins", mode="before")
    @classmethod
    def parse_cors_origins(cls, value):
        if isinstance(value, str):
            value = value.strip()
            if value.startswith("["):
                import json

                value = json.loads(value)
            else:
                value = value.split(",")
        return [origin.strip().rstrip("/") for origin in value if origin and origin.strip()]

    @field_validator("dev_2fa_code", "db_ssl_ca", "smtp_host", "smtp_user", "smtp_pass", "smtp_from", mode="before")
    @classmethod
    def empty_string_to_none(cls, value):
        if isinstance(value, str) and not value.strip():
            return None
        return value

    @field_validator("environment", mode="before")
    @classmethod
    def normalize_environment(cls, value):
        return str(value).strip().lower()

    @property
    def is_production(self) -> bool:
        return self.environment in {"production", "prod", "produccion"}

    @property
    def db_connect_args(self) -> dict:
        if self.db_ssl_ca:
            return {"ssl": {"ca": self.db_ssl_ca}}
        return {}

    @property
    def docs_enabled(self) -> bool:
        if self.enable_docs is not None:
            return self.enable_docs
        return not self.is_production

    @model_validator(mode="after")
    def validate_production(self):
        if not self.is_production:
            return self

        errors: list[str] = []
        if self.jwt_secret_key in INSECURE_JWT_SECRETS or len(self.jwt_secret_key) < MIN_JWT_SECRET_LENGTH:
            errors.append(
                f"JWT_SECRET_KEY debe ser una clave aleatoria de al menos {MIN_JWT_SECRET_LENGTH} caracteres"
            )
        if self.dev_2fa_code:
            errors.append("DEV_2FA_CODE debe estar vacio en produccion")
        if not all([self.smtp_host, self.smtp_user, self.smtp_pass, self.smtp_from or self.smtp_user]):
            errors.append(
                "SMTP_HOST, SMTP_USER, SMTP_PASS y SMTP_FROM son obligatorios en produccion "
                "(2FA y recuperacion de contrasena)"
            )
        if self.debug:
            errors.append("DEBUG/APP_DEBUG debe ser false en produccion")
        if any("localhost" in o or "127.0.0.1" in o for o in self.cors_origins):
            errors.append("CORS_ORIGINS no debe incluir localhost en produccion")
        if "localhost" in self.frontend_url or "127.0.0.1" in self.frontend_url:
            errors.append("FRONTEND_URL debe ser la direccion publica del frontend")

        if errors:
            raise ValueError(
                "Configuracion de produccion invalida:\n- " + "\n- ".join(errors)
            )
        return self


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
