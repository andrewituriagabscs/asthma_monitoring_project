# backend/api/views/email_views.py
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
from django.core.mail import send_mail
import logging
from api.email_service import EmailService

logger = logging.getLogger(__name__)

@api_view(['POST'])
@permission_classes([AllowAny])
def send_otp_email(request):
    """
    Send OTP email to user during registration
    
    POST /api/send-otp-email/
    {
        "email": "user@example.com",
        "name": "John",
        "otp": "123456"
    }
    """
    try:
        email = request.data.get('email')
        name = request.data.get('name')
        otp = request.data.get('otp')
        
        if not all([email, name, otp]):
            return Response(
                {'error': 'Missing required fields: email, name, otp'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Send email
        success = EmailService.send_otp_email(email, name, otp)
        
        if success:
            return Response(
                {'success': True, 'message': f'OTP sent to {email}'},
                status=status.HTTP_200_OK
            )
        else:
            return Response(
                {'success': False, 'message': 'Failed to send OTP email'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
            
    except Exception as e:
        logger.error(f'OTP email error: {str(e)}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
@permission_classes([AllowAny])
def send_welcome_email(request):
    """
    Send welcome email after successful registration
    
    POST /api/send-welcome-email/
    {
        "email": "user@example.com",
        "name": "John"
    }
    """
    try:
        email = request.data.get('email')
        name = request.data.get('name')
        
        if not all([email, name]):
            return Response(
                {'error': 'Missing required fields: email, name'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Send email
        success = EmailService.send_welcome_email(email, name)
        
        if success:
            return Response(
                {'success': True, 'message': f'Welcome email sent to {email}'},
                status=status.HTTP_200_OK
            )
        else:
            return Response(
                {'success': False, 'message': 'Failed to send welcome email'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
            
    except Exception as e:
        logger.error(f'Welcome email error: {str(e)}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def send_emergency_alert(request):
    """
    Send emergency alert email
    
    POST /api/send-emergency-alert/
    {
        "email": "user@example.com",
        "name": "John",
        "emergency_contact_name": "Jane",
        "emergency_contact_phone": "+1234567890",
        "alert_level": 3,
        "sensor_data": {
            "spo2": 88,
            "heart_rate": 120,
            "breathing_rate": 35,
            "peak_flow": 250,
            "timestamp": "2024-01-15 14:30:00"
        }
    }
    """
    try:
        email = request.data.get('email')
        name = request.data.get('name')
        alert_level = request.data.get('alert_level')
        sensor_data = request.data.get('sensor_data', {})
        emergency_contact = {
            'name': request.data.get('emergency_contact_name'),
            'phone': request.data.get('emergency_contact_phone')
        }
        
        if not all([email, name, alert_level, sensor_data]):
            return Response(
                {'error': 'Missing required fields'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Send email
        success = EmailService.send_emergency_alert_email(
            email, name, alert_level, sensor_data, emergency_contact
        )
        
        if success:
            return Response(
                {'success': True, 'message': f'Alert email sent to {email}'},
                status=status.HTTP_200_OK
            )
        else:
            return Response(
                {'success': False, 'message': 'Failed to send alert email'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
            
    except Exception as e:
        logger.error(f'Emergency alert error: {str(e)}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
