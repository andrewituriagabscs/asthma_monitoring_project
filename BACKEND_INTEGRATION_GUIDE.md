# Backend Integration Guide - Sensor Data Sync with Django

## Problem: No Central Database
Currently, sensor readings are only stored locally on the device. When users logout or switch devices, data is lost.

## Solution: Backend Sync
Add these Django endpoints to store sensor data centrally in MySQL database.

---

## 🗄️ Required Django Backend Endpoints

### 1. Create/Save Sensor Reading
**Endpoint:** `POST /api/sensor-readings/`

**Request Headers:**
```
Authorization: Bearer {auth_token}
Content-Type: application/json
```

**Request Body:**
```json
{
  "user_id": "user123",
  "device_id": "esp32_001",
  "breathing_rate": 18.5,
  "spo2": 96.5,
  "heart_rate": 72,
  "peak_flow": 380,
  "cough_detected": false,
  "level": 1,
  "level_status": "GREEN",
  "timestamp": "2026-01-08T10:30:00Z"
}
```

**Response (201 Created):**
```json
{
  "id": "reading_001",
  "user_id": "user123",
  "created_at": "2026-01-08T10:30:00Z",
  "message": "Reading saved successfully"
}
```

---

### 2. Get Sensor Readings (with filters)
**Endpoint:** `GET /api/sensor-readings/?user_id=user123&start_date=2026-01-01T00:00:00Z&end_date=2026-01-08T23:59:59Z`

**Request Headers:**
```
Authorization: Bearer {auth_token}
```

**Response (200 OK):**
```json
[
  {
    "id": "reading_001",
    "user_id": "user123",
    "device_id": "esp32_001",
    "breathing_rate": 18,
    "spo2": 96.5,
    "heart_rate": 72,
    "peak_flow": 380,
    "cough_detected": false,
    "level": 1,
    "level_status": "GREEN",
    "timestamp": "2026-01-08T10:30:00Z"
  },
  {
    "id": "reading_002",
    "user_id": "user123",
    "device_id": "esp32_001",
    "breathing_rate": 25,
    "spo2": 92,
    "heart_rate": 85,
    "peak_flow": 300,
    "cough_detected": true,
    "level": 2,
    "level_status": "YELLOW",
    "timestamp": "2026-01-08T11:00:00Z"
  }
]
```

---

### 3. Get Alert Statistics
**Endpoint:** `GET /api/sensor-statistics/?user_id=user123&start_date=2026-01-01T00:00:00Z&end_date=2026-01-08T23:59:59Z`

**Response (200 OK):**
```json
{
  "total_readings": 100,
  "level_1_count": 75,
  "level_2_count": 20,
  "level_3_count": 5,
  "average_spo2": 95.2,
  "average_breathing_rate": 19.5,
  "average_peak_flow": 380,
  "worst_level": 3,
  "date_range": "7 days"
}
```

---

### 4. Delete Old Readings (cleanup)
**Endpoint:** `DELETE /api/sensor-readings/?older_than_days=30`

**Response (200 OK):**
```json
{
  "deleted_count": 150,
  "message": "Old readings deleted"
}
```

---

## 📊 Django Model Structure

```python
from django.db import models
from django.contrib.auth.models import User

class SensorReading(models.Model):
    LEVEL_CHOICES = [
        (1, 'GREEN'),
        (2, 'YELLOW'),
        (3, 'RED'),
    ]
    
    id = models.CharField(max_length=100, primary_key=True)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='sensor_readings')
    device_id = models.CharField(max_length=100)
    
    breathing_rate = models.FloatField()  # breaths per minute
    spo2 = models.FloatField()            # blood oxygen %
    heart_rate = models.FloatField()      # beats per minute
    peak_flow = models.FloatField()       # L/min
    cough_detected = models.BooleanField(default=False)
    
    level = models.IntegerField(choices=LEVEL_CHOICES)  # 1, 2, or 3
    level_status = models.CharField(max_length=10)      # GREEN, YELLOW, RED
    
    timestamp = models.DateTimeField()
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        ordering = ['-timestamp']
        indexes = [
            models.Index(fields=['user', 'timestamp']),
            models.Index(fields=['user', 'level']),
        ]
    
    def __str__(self):
        return f"{self.user.email} - {self.level_status} - {self.timestamp}"
```

---

## 🔧 Django View Implementation

```python
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django.utils import timezone
from datetime import timedelta

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def create_sensor_reading(request):
    """Create a new sensor reading"""
    data = request.data
    
    reading = SensorReading.objects.create(
        id=f"reading_{timezone.now().timestamp()}",
        user=request.user,
        device_id=data.get('device_id'),
        breathing_rate=data.get('breathing_rate'),
        spo2=data.get('spo2'),
        heart_rate=data.get('heart_rate'),
        peak_flow=data.get('peak_flow'),
        cough_detected=data.get('cough_detected', False),
        level=data.get('level'),
        level_status=data.get('level_status'),
        timestamp=data.get('timestamp'),
    )
    
    return Response({
        'id': reading.id,
        'message': 'Reading saved successfully'
    }, status=status.HTTP_201_CREATED)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_sensor_readings(request):
    """Get sensor readings with optional date filtering"""
    user_id = request.query_params.get('user_id')
    start_date = request.query_params.get('start_date')
    end_date = request.query_params.get('end_date')
    
    # Security: only allow user to view their own readings
    if str(request.user.id) != user_id:
        return Response(
            {'error': 'Unauthorized'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    readings = SensorReading.objects.filter(user=request.user)
    
    if start_date and end_date:
        start = timezone.datetime.fromisoformat(start_date)
        end = timezone.datetime.fromisoformat(end_date)
        readings = readings.filter(timestamp__gte=start, timestamp__lte=end)
    
    serializer = SensorReadingSerializer(readings, many=True)
    return Response(serializer.data)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_statistics(request):
    """Get alert statistics for a date range"""
    user_id = request.query_params.get('user_id')
    start_date = request.query_params.get('start_date')
    end_date = request.query_params.get('end_date')
    
    if str(request.user.id) != user_id:
        return Response({'error': 'Unauthorized'}, status=status.HTTP_403_FORBIDDEN)
    
    readings = SensorReading.objects.filter(user=request.user)
    
    if start_date and end_date:
        start = timezone.datetime.fromisoformat(start_date)
        end = timezone.datetime.fromisoformat(end_date)
        readings = readings.filter(timestamp__gte=start, timestamp__lte=end)
    
    return Response({
        'total_readings': readings.count(),
        'level_1_count': readings.filter(level=1).count(),
        'level_2_count': readings.filter(level=2).count(),
        'level_3_count': readings.filter(level=3).count(),
        'average_spo2': readings.aggregate(Avg('spo2'))['spo2__avg'],
        'average_breathing_rate': readings.aggregate(Avg('breathing_rate'))['breathing_rate__avg'],
        'average_peak_flow': readings.aggregate(Avg('peak_flow'))['peak_flow__avg'],
    })
```

---

## 🚀 Usage in Flutter App

### 1. Initialize sync service after login
```dart
// In login_page.dart after successful login
final syncService = SensorSyncService();
syncService.initialize(
  authToken: loginResult['token'],
  userId: loginResult['user']['id'],
);

// Setup auto-sync every 5 minutes
await syncService.setupAutoSync();
```

### 2. Auto-sync readings as they come in
```dart
// In sensor_data_service.dart after getting a new reading
final syncService = SensorSyncService();
await syncService.syncReading(reading); // Send to backend immediately
```

### 3. Fetch readings from backend
```dart
// Get data from server
final readings = await syncService.fetchReadingsFromBackend(
  startDate: DateTime.now().subtract(Duration(days: 7)),
  endDate: DateTime.now(),
);
```

---

## ✅ Benefits of Backend Integration

- ✅ **Data Persistence**: All readings stored in MySQL database
- ✅ **Multi-Device Access**: Login from any device and see all data
- ✅ **No Data Loss**: Even if app deleted, data on server
- ✅ **Doctor Access**: Doctors can view patient history
- ✅ **Analytics**: Server can generate reports and statistics
- ✅ **Compliance**: Medical data backup for regulations
- ✅ **Sharing**: Easy to export for medical consultations
- ✅ **Real-time Alerts**: Backend can send push notifications

---

## 🔐 Security Considerations

- ✅ All requests require JWT authentication
- ✅ Users can only access their own data
- ✅ Backend validates all sensor data
- ✅ HTTPS/SSL encryption for data in transit
- ✅ Database encryption for sensitive readings
- ✅ Audit logging of all data access

---

## 📝 Implementation Checklist

- [ ] Create Django SensorReading model
- [ ] Create serializers and viewsets
- [ ] Add API endpoints to urls.py
- [ ] Setup database migrations
- [ ] Update Flutter app to call sync service
- [ ] Test multi-device sync
- [ ] Setup auto-sync on app start
- [ ] Add offline mode (queue readings when offline)
- [ ] Setup backup job (nightly export)
