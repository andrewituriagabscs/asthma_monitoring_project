from datetime import datetime
from pydantic import BaseModel, EmailStr, Field


class UserCreate(BaseModel):
    email: EmailStr
    password: str = Field(..., min_length=6)
    full_name: str | None = None


class UserOut(BaseModel):
    id: int
    email: str
    full_name: str | None
    created_at: datetime

    class Config:
        from_attributes = True


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"


class DeviceCreate(BaseModel):
    device_name: str
    device_ip: str | None = None
    temp_threshold_high: float = 37.0
    temp_threshold_low: float = 36.0
    humidity_threshold: float = 70.0


class DeviceOut(BaseModel):
    id: int
    device_name: str
    device_ip: str | None
    is_active: bool
    temp_threshold_high: float
    temp_threshold_low: float
    humidity_threshold: float
    created_at: datetime

    class Config:
        from_attributes = True


class ReadingCreate(BaseModel):
    device_id: int
    temperature: float = Field(..., description="Temperature in C")
    humidity: float = Field(..., description="Humidity %")
    flex: float = Field(..., description="Flex value")
    sound: float = Field(..., description="Sound level")
    bpm: float | None = Field(None, description="Heart rate in beats per minute")
    spo2: float | None = Field(None, description="Oxygen saturation %")
    timestamp: datetime | None = None


class ReadingOut(BaseModel):
    id: int
    device_id: int
    temperature: float
    humidity: float
    flex: float
    sound: float
    bpm: float | None
    spo2: float | None
    timestamp: datetime

    class Config:
        from_attributes = True


# ========================= SYMPTOM SCHEMAS =========================
class SymptomCreate(BaseModel):
    symptom_type: str = Field(..., description="Type: wheezing, cough, shortness_of_breath, etc.")
    severity: int = Field(..., ge=1, le=10, description="Severity 1-10")
    description: str | None = None
    timestamp: datetime | None = None


class SymptomOut(BaseModel):
    id: int
    symptom_type: str
    severity: int
    description: str | None
    timestamp: datetime

    class Config:
        from_attributes = True


# ========================= TRIGGER SCHEMAS =========================
class TriggerCreate(BaseModel):
    trigger_type: str = Field(..., description="Type: pollen, exercise, cold, dust, pet, etc.")
    description: str | None = None
    timestamp: datetime | None = None


class TriggerOut(BaseModel):
    id: int
    trigger_type: str
    description: str | None
    timestamp: datetime

    class Config:
        from_attributes = True


# ========================= MEDICATION SCHEMAS =========================
class MedicationCreate(BaseModel):
    medication_name: str
    dose: str | None = None
    dosage_unit: str | None = None
    timestamp: datetime | None = None


class MedicationOut(BaseModel):
    id: int
    medication_name: str
    dose: str | None
    dosage_unit: str | None
    timestamp: datetime

    class Config:
        from_attributes = True


# ========================= ALERT SCHEMAS =========================
class AlertCreate(BaseModel):
    metric_type: str = Field(..., description="Type: sound, bpm, spo2")
    threshold_value: float
    is_enabled: bool = True


class AlertOut(BaseModel):
    id: int
    metric_type: str
    threshold_value: float
    is_enabled: bool
    created_at: datetime

    class Config:
        from_attributes = True


# ========================= DOCTOR SHARE SCHEMAS =========================
class DoctorShareCreate(BaseModel):
    doctor_name: str | None = None
    doctor_email: str | None = None


class DoctorShareOut(BaseModel):
    id: int
    share_token: str
    doctor_name: str | None
    doctor_email: str | None
    created_at: datetime
    expires_at: datetime | None

    class Config:
        from_attributes = True
