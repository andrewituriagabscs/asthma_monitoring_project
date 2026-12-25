from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app import models, schemas, security


async def create_user(db: AsyncSession, payload: schemas.UserCreate) -> models.User:
    user = models.User(
        email=payload.email,
        password_hash=security.hash_password(payload.password),
        full_name=payload.full_name,
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    return user


async def get_user_by_email(db: AsyncSession, email: str) -> models.User | None:
    stmt = select(models.User).where(models.User.email == email)
    result = await db.execute(stmt)
    return result.scalar_one_or_none()


async def get_user(db: AsyncSession, user_id: int) -> models.User | None:
    return await db.get(models.User, user_id)


async def create_device(db: AsyncSession, user_id: int, payload: schemas.DeviceCreate) -> models.Device:
    device = models.Device(
        user_id=user_id,
        device_name=payload.device_name,
        device_ip=payload.device_ip,
        temp_threshold_high=payload.temp_threshold_high,
        temp_threshold_low=payload.temp_threshold_low,
        humidity_threshold=payload.humidity_threshold,
    )
    db.add(device)
    await db.commit()
    await db.refresh(device)
    return device


async def get_user_devices(db: AsyncSession, user_id: int) -> list[models.Device]:
    stmt = select(models.Device).where(models.Device.user_id == user_id)
    result = await db.execute(stmt)
    return list(result.scalars().all())


async def create_reading(db: AsyncSession, payload: schemas.ReadingCreate, user_id: int) -> models.Reading:
    reading = models.Reading(
        user_id=user_id,
        device_id=payload.device_id,
        temperature=payload.temperature,
        humidity=payload.humidity,
        flex=payload.flex,
        sound=payload.sound,
        timestamp=payload.timestamp,
    )
    db.add(reading)
    await db.commit()
    await db.refresh(reading)
    return reading


async def get_user_readings(db: AsyncSession, user_id: int, device_id: int | None = None, limit: int = 100) -> list[models.Reading]:
    stmt = select(models.Reading).where(models.Reading.user_id == user_id)
    if device_id:
        stmt = stmt.where(models.Reading.device_id == device_id)
    stmt = stmt.order_by(models.Reading.timestamp.desc()).limit(limit)
    result = await db.execute(stmt)
    return list(result.scalars().all())


# ========================= SYMPTOM CRUD =========================
async def create_symptom(db: AsyncSession, user_id: int, payload: schemas.SymptomCreate) -> models.Symptom:
    symptom = models.Symptom(
        user_id=user_id,
        symptom_type=payload.symptom_type,
        severity=payload.severity,
        description=payload.description,
        timestamp=payload.timestamp,
    )
    db.add(symptom)
    await db.commit()
    await db.refresh(symptom)
    return symptom


async def get_user_symptoms(db: AsyncSession, user_id: int, limit: int = 100) -> list[models.Symptom]:
    stmt = select(models.Symptom).where(models.Symptom.user_id == user_id).order_by(models.Symptom.timestamp.desc()).limit(limit)
    result = await db.execute(stmt)
    return list(result.scalars().all())


# ========================= TRIGGER CRUD =========================
async def create_trigger(db: AsyncSession, user_id: int, payload: schemas.TriggerCreate) -> models.Trigger:
    trigger = models.Trigger(
        user_id=user_id,
        trigger_type=payload.trigger_type,
        description=payload.description,
        timestamp=payload.timestamp,
    )
    db.add(trigger)
    await db.commit()
    await db.refresh(trigger)
    return trigger


async def get_user_triggers(db: AsyncSession, user_id: int, limit: int = 100) -> list[models.Trigger]:
    stmt = select(models.Trigger).where(models.Trigger.user_id == user_id).order_by(models.Trigger.timestamp.desc()).limit(limit)
    result = await db.execute(stmt)
    return list(result.scalars().all())


# ========================= MEDICATION CRUD =========================
async def create_medication(db: AsyncSession, user_id: int, payload: schemas.MedicationCreate) -> models.Medication:
    medication = models.Medication(
        user_id=user_id,
        medication_name=payload.medication_name,
        dose=payload.dose,
        dosage_unit=payload.dosage_unit,
        timestamp=payload.timestamp,
    )
    db.add(medication)
    await db.commit()
    await db.refresh(medication)
    return medication


async def get_user_medications(db: AsyncSession, user_id: int, limit: int = 100) -> list[models.Medication]:
    stmt = select(models.Medication).where(models.Medication.user_id == user_id).order_by(models.Medication.timestamp.desc()).limit(limit)
    result = await db.execute(stmt)
    return list(result.scalars().all())


# ========================= ALERT CRUD =========================
async def create_alert(db: AsyncSession, user_id: int, payload: schemas.AlertCreate) -> models.Alert:
    alert = models.Alert(
        user_id=user_id,
        metric_type=payload.metric_type,
        threshold_value=payload.threshold_value,
        is_enabled=payload.is_enabled,
    )
    db.add(alert)
    await db.commit()
    await db.refresh(alert)
    return alert


async def get_user_alerts(db: AsyncSession, user_id: int) -> list[models.Alert]:
    stmt = select(models.Alert).where(models.Alert.user_id == user_id)
    result = await db.execute(stmt)
    return list(result.scalars().all())


async def update_alert(db: AsyncSession, alert_id: int, user_id: int, payload: schemas.AlertCreate) -> models.Alert | None:
    alert = await db.get(models.Alert, alert_id)
    if alert and alert.user_id == user_id:
        alert.is_enabled = payload.is_enabled
        alert.threshold_value = payload.threshold_value
        await db.commit()
        await db.refresh(alert)
    return alert


async def delete_alert(db: AsyncSession, alert_id: int, user_id: int) -> bool:
    alert = await db.get(models.Alert, alert_id)
    if alert and alert.user_id == user_id:
        await db.delete(alert)
        await db.commit()
        return True
    return False


# ========================= DOCTOR SHARE CRUD =========================
import uuid

async def create_doctor_share(db: AsyncSession, user_id: int, payload: schemas.DoctorShareCreate) -> models.DoctorShare:
    share = models.DoctorShare(
        user_id=user_id,
        share_token=str(uuid.uuid4()),
        doctor_name=payload.doctor_name,
        doctor_email=payload.doctor_email,
    )
    db.add(share)
    await db.commit()
    await db.refresh(share)
    return share


async def get_user_shares(db: AsyncSession, user_id: int) -> list[models.DoctorShare]:
    stmt = select(models.DoctorShare).where(models.DoctorShare.user_id == user_id)
    result = await db.execute(stmt)
    return list(result.scalars().all())


async def get_share_by_token(db: AsyncSession, share_token: str) -> models.DoctorShare | None:
    stmt = select(models.DoctorShare).where(models.DoctorShare.share_token == share_token)
    result = await db.execute(stmt)
    return result.scalar_one_or_none()
