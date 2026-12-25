from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from sqlalchemy.ext.asyncio import AsyncSession

from app import crud, models, schemas, security
from app.db import Base, engine, get_session

app = FastAPI(title="Asthma Monitoring API", version="1.0.0")
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="login")


async def get_current_user(token: str = Depends(oauth2_scheme), db: AsyncSession = Depends(get_session)) -> models.User:
    """Verify JWT token and return current user"""
    payload = security.verify_token(token)
    if not payload or "sub" not in payload:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token")
    
    user = await crud.get_user(db, int(payload["sub"]))
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")
    return user


@app.on_event("startup")
async def on_startup():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)


@app.get("/health", tags=["health"])
async def health() -> dict:
    return {"status": "ok"}


# ========================= AUTH ENDPOINTS =========================
@app.post("/register", response_model=schemas.UserOut, tags=["auth"])
async def register(payload: schemas.UserCreate, db: AsyncSession = Depends(get_session)):
    """Register a new user"""
    existing_user = await crud.get_user_by_email(db, payload.email)
    if existing_user:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email already registered")
    
    user = await crud.create_user(db, payload)
    return user


@app.post("/login", response_model=schemas.Token, tags=["auth"])
async def login(form_data: OAuth2PasswordRequestForm = Depends(), db: AsyncSession = Depends(get_session)):
    """Login with email and password, return JWT token"""
    user = await crud.get_user_by_email(db, form_data.username)  # OAuth2 expects username field
    if not user or not security.verify_password(form_data.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid credentials")
    
    token = security.create_access_token(data={"sub": str(user.id)})
    return schemas.Token(access_token=token, token_type="bearer")


@app.get("/me", response_model=schemas.UserOut, tags=["auth"])
async def get_me(current_user: models.User = Depends(get_current_user)):
    """Get current user profile"""
    return current_user


# ========================= DEVICE ENDPOINTS =========================
@app.post("/devices", response_model=schemas.DeviceOut, tags=["devices"])
async def create_device(payload: schemas.DeviceCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Create a new device for the current user"""
    device = await crud.create_device(db, current_user.id, payload)
    return device


@app.get("/devices", response_model=list[schemas.DeviceOut], tags=["devices"])
async def get_devices(current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Get all devices for the current user"""
    devices = await crud.get_user_devices(db, current_user.id)
    return devices


# ========================= READINGS ENDPOINTS =========================
@app.post("/readings", response_model=schemas.ReadingOut, tags=["readings"])
async def create_reading(payload: schemas.ReadingCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Create a new sensor reading for the current user"""
    # Verify device belongs to user
    device = await db.get(models.Device, payload.device_id)
    if not device or device.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Device not found")
    
    reading = await crud.create_reading(db, payload, current_user.id)
    return reading


@app.get("/readings", response_model=list[schemas.ReadingOut], tags=["readings"])
async def get_readings(device_id: int | None = None, limit: int = 100, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Get readings for the current user, optionally filtered by device"""
    readings = await crud.get_user_readings(db, current_user.id, device_id=device_id, limit=limit)
    return readings


# ========================= SYMPTOM ENDPOINTS =========================
@app.post("/symptoms", response_model=schemas.SymptomOut, tags=["symptoms"])
async def create_symptom(payload: schemas.SymptomCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Log a new symptom for the current user"""
    symptom = await crud.create_symptom(db, current_user.id, payload)
    return symptom


@app.get("/symptoms", response_model=list[schemas.SymptomOut], tags=["symptoms"])
async def get_symptoms(limit: int = 100, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Get symptom history for the current user"""
    symptoms = await crud.get_user_symptoms(db, current_user.id, limit=limit)
    return symptoms


# ========================= TRIGGER ENDPOINTS =========================
@app.post("/triggers", response_model=schemas.TriggerOut, tags=["triggers"])
async def create_trigger(payload: schemas.TriggerCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Log a new trigger for the current user"""
    trigger = await crud.create_trigger(db, current_user.id, payload)
    return trigger


@app.get("/triggers", response_model=list[schemas.TriggerOut], tags=["triggers"])
async def get_triggers(limit: int = 100, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Get trigger history for the current user"""
    triggers = await crud.get_user_triggers(db, current_user.id, limit=limit)
    return triggers


# ========================= MEDICATION ENDPOINTS =========================
@app.post("/medications", response_model=schemas.MedicationOut, tags=["medications"])
async def create_medication(payload: schemas.MedicationCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Log a new medication dose for the current user"""
    medication = await crud.create_medication(db, current_user.id, payload)
    return medication


@app.get("/medications", response_model=list[schemas.MedicationOut], tags=["medications"])
async def get_medications(limit: int = 100, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Get medication history for the current user"""
    medications = await crud.get_user_medications(db, current_user.id, limit=limit)
    return medications


# ========================= ALERT ENDPOINTS =========================
@app.post("/alerts", response_model=schemas.AlertOut, tags=["alerts"])
async def create_alert(payload: schemas.AlertCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Create a new alert threshold for the current user"""
    alert = await crud.create_alert(db, current_user.id, payload)
    return alert


@app.get("/alerts", response_model=list[schemas.AlertOut], tags=["alerts"])
async def get_alerts(current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Get all alerts for the current user"""
    alerts = await crud.get_user_alerts(db, current_user.id)
    return alerts


@app.put("/alerts/{alert_id}", response_model=schemas.AlertOut, tags=["alerts"])
async def update_alert(alert_id: int, payload: schemas.AlertCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Update an alert threshold"""
    alert = await crud.update_alert(db, alert_id, current_user.id, payload)
    if not alert:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Alert not found")
    return alert


@app.delete("/alerts/{alert_id}", tags=["alerts"])
async def delete_alert(alert_id: int, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Delete an alert"""
    success = await crud.delete_alert(db, alert_id, current_user.id)
    if not success:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Alert not found")
    return {"message": "Alert deleted"}


# ========================= DOCTOR SHARE ENDPOINTS =========================
@app.post("/doctor-shares", response_model=schemas.DoctorShareOut, tags=["sharing"])
async def create_doctor_share(payload: schemas.DoctorShareCreate, current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Create a shareable link for doctors"""
    share = await crud.create_doctor_share(db, current_user.id, payload)
    return share


@app.get("/doctor-shares", response_model=list[schemas.DoctorShareOut], tags=["sharing"])
async def get_doctor_shares(current_user: models.User = Depends(get_current_user), db: AsyncSession = Depends(get_session)):
    """Get all doctor share links for the current user"""
    shares = await crud.get_user_shares(db, current_user.id)
    return shares


@app.get("/doctor-shares/{share_token}", tags=["sharing"])
async def view_shared_data(share_token: str, db: AsyncSession = Depends(get_session)):
    """View shared data using a doctor share token"""
    share = await crud.get_share_by_token(db, share_token)
    if not share:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Share not found or expired")
    
    # Get user's recent readings, symptoms, triggers
    readings = await crud.get_user_readings(db, share.user_id, limit=100)
    symptoms = await crud.get_user_symptoms(db, share.user_id, limit=50)
    triggers = await crud.get_user_triggers(db, share.user_id, limit=50)
    
    return {
        "doctor_name": share.doctor_name,
        "patient_name": (await crud.get_user(db, share.user_id)).full_name,
        "readings": readings,
        "symptoms": symptoms,
        "triggers": triggers,
        "shared_at": share.created_at,
    }

