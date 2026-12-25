# Phase 1 - Manual Backend Testing Guide

## Prerequisites

- Docker Desktop running
- Backend started: `cd backend && docker-compose up --build`
- curl or Postman installed (for API testing)
- Terminal open in project root

## Step-by-Step Testing

### Step 1: Start Backend

```bash
cd backend
docker-compose up --build
```

Wait for output like:
```
mysql         | [Entrypoint] MySQL Server is running.
fastapi       | Uvicorn running on http://0.0.0.0:8000
```

### Step 2: Health Check

```bash
curl http://localhost:8000/health
```

**Expected Output:**
```json
{"status":"ok"}
```

### Step 3: Register User

```bash
curl -X POST http://localhost:8000/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "chris@example.com",
    "password": "password123",
    "full_name": "Chris"
  }'
```

**Expected Output:**
```json
{
  "id": 1,
  "email": "chris@example.com",
  "full_name": "Chris",
  "created_at": "2025-01-05T12:34:56.789123"
}
```

### Step 4: Login

```bash
curl -X POST http://localhost:8000/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=chris@example.com&password=password123"
```

**Expected Output:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "bearer"
}
```

**⚠️ IMPORTANT**: Copy the `access_token` value (the long string). You'll use it in all following requests.

Set it as a variable for easier copying:
```bash
export TOKEN="YOUR_TOKEN_HERE"
```

### Step 5: Get Current User

```bash
curl -X GET http://localhost:8000/me \
  -H "Authorization: Bearer $TOKEN"
```

**Expected Output:**
```json
{
  "id": 1,
  "email": "chris@example.com",
  "full_name": "Chris",
  "created_at": "2025-01-05T12:34:56.789123"
}
```

### Step 6: Create Device

```bash
curl -X POST http://localhost:8000/devices \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "device_name": "ESP32-Bedroom",
    "device_ip": "192.168.1.100",
    "temp_threshold_high": 37.0,
    "temp_threshold_low": 36.0,
    "humidity_threshold": 70.0
  }'
```

**Expected Output:**
```json
{
  "id": 1,
  "device_name": "ESP32-Bedroom",
  "device_ip": "192.168.1.100",
  "is_active": true,
  "temp_threshold_high": 37.0,
  "temp_threshold_low": 36.0,
  "humidity_threshold": 70.0,
  "created_at": "2025-01-05T12:34:56.789123"
}
```

**⚠️ IMPORTANT**: Copy the device `id` (should be 1). You'll use it for readings.

### Step 7: List Devices

```bash
curl -X GET http://localhost:8000/devices \
  -H "Authorization: Bearer $TOKEN"
```

**Expected Output:**
```json
[
  {
    "id": 1,
    "device_name": "ESP32-Bedroom",
    "device_ip": "192.168.1.100",
    "is_active": true,
    "temp_threshold_high": 37.0,
    "temp_threshold_low": 36.0,
    "humidity_threshold": 70.0,
    "created_at": "2025-01-05T12:34:56.789123"
  }
]
```

### Step 8: Create Reading

```bash
curl -X POST http://localhost:8000/readings \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "device_id": 1,
    "temperature": 36.5,
    "humidity": 65.2,
    "flex": 45.3,
    "sound": 78.5,
    "timestamp": "2025-01-05T12:35:00Z"
  }'
```

**Expected Output:**
```json
{
  "id": 1,
  "device_id": 1,
  "temperature": 36.5,
  "humidity": 65.2,
  "flex": 45.3,
  "sound": 78.5,
  "timestamp": "2025-01-05T12:35:00"
}
```

### Step 9: Get Readings (All)

```bash
curl -X GET http://localhost:8000/readings \
  -H "Authorization: Bearer $TOKEN"
```

**Expected Output:**
```json
[
  {
    "id": 1,
    "device_id": 1,
    "temperature": 36.5,
    "humidity": 65.2,
    "flex": 45.3,
    "sound": 78.5,
    "timestamp": "2025-01-05T12:35:00"
  }
]
```

### Step 10: Get Readings (Filtered by Device)

```bash
curl -X GET "http://localhost:8000/readings?device_id=1" \
  -H "Authorization: Bearer $TOKEN"
```

**Expected Output:** Same as Step 9 (only readings from device 1)

### Step 11: Test User Isolation

Register a second user and verify they can't see first user's devices:

```bash
# Register user 2
curl -X POST http://localhost:8000/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "john@example.com",
    "password": "password456",
    "full_name": "John"
  }'

# Login as user 2
curl -X POST http://localhost:8000/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=john@example.com&password=password456"

# Copy new token
export TOKEN2="NEW_TOKEN_HERE"

# Try to get devices - should be empty
curl -X GET http://localhost:8000/devices \
  -H "Authorization: Bearer $TOKEN2"
```

**Expected Output:**
```json
[]  # Empty list - user 2 has no devices
```

### Step 12: Test Invalid Token

```bash
curl -X GET http://localhost:8000/devices \
  -H "Authorization: Bearer invalid_token_here"
```

**Expected Output:**
```json
{
  "detail": "Invalid token"
}
```

HTTP Status: 401

### Step 13: Test Missing Auth Header

```bash
curl -X GET http://localhost:8000/devices
```

**Expected Output:**
```json
{
  "detail": "Not authenticated"
}
```

HTTP Status: 401

## Troubleshooting

### Backend won't start
- Check Docker Desktop is running: `docker ps`
- Check port 8000 is free: `lsof -i :8000`
- Check MySQL is healthy: `docker ps` (look for "healthy" status)

### "Connection refused" error
- Backend not running: `docker-compose up --build` in backend folder
- Wrong IP: Use localhost (127.0.0.1) not your machine IP for local testing

### "Invalid token" error
- Token expired (valid 30 days from login)
- Token was copied incorrectly
- Login again and use new token

### Database errors
- Check MySQL container is healthy: `docker logs mysql_asthma`
- Check volume permissions: `docker volume ls | grep asthma`
- Restart containers: `docker-compose down && docker-compose up --build`

### Device not found error
- Device doesn't exist: Use device ID from create response
- Device belongs to different user: Make sure using correct token
- Device was deleted: Create new device

## Advanced Testing with Postman

1. Create new collection "Asthma Monitor"
2. Create environment variable: `base_url = http://localhost:8000`
3. Create environment variable: `token = your_token_here`
4. Create requests:
   - POST {{base_url}}/register
   - POST {{base_url}}/login
   - GET {{base_url}}/devices (header: Authorization: Bearer {{token}})
   - POST {{base_url}}/devices (header: Authorization: Bearer {{token}})
   - POST {{base_url}}/readings (header: Authorization: Bearer {{token}})
   - GET {{base_url}}/readings (header: Authorization: Bearer {{token}})

## Performance Testing

### Bulk create readings (stress test)

```bash
for i in {1..100}; do
  curl -X POST http://localhost:8000/readings \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{
      \"device_id\": 1,
      \"temperature\": $((360 + RANDOM % 50)),
      \"humidity\": $((500 + RANDOM % 500)),
      \"flex\": $((RANDOM % 100)),
      \"sound\": $((RANDOM % 100))
    }" \
    -w "\n%{http_code}\n"
done
```

Expected: All return 200 status

## Summary

If all 13 steps pass, the backend is ready for Flutter integration! ✅

Next: Run Flutter app and test the full user flow.
