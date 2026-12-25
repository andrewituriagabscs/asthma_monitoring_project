# backend/api/views/sms_views.py
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
import logging
from api.sms_service import SMSService

logger = logging.getLogger(__name__)

@api_view(['POST'])
@permission_classes([AllowAny])
def send_sms(request):
    """
    Send SMS message
    
    POST /api/send-sms/
    {
        "phone_number": "+12025551234",
        "message": "Test message"
    }
    """
    try:
        phone_number = request.data.get('phone_number')
        message = request.data.get('message')
        
        if not phone_number or not message:
            return Response(
                {'error': 'Missing required fields: phone_number, message'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Send SMS
        success = SMSService.send_sms(phone_number, message)
        
        if success:
            return Response(
                {'success': True, 'message': f'SMS sent to {phone_number}'},
                status=status.HTTP_200_OK
            )
        else:
            return Response(
                {'success': False, 'message': 'Failed to send SMS'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
            
    except Exception as e:
        logger.error(f"Error in send_sms: {str(e)}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
@permission_classes([AllowAny])
def send_emergency_alert(request):
    """
    Send emergency alert SMS
    
    POST /api/send-emergency-alert/
    {
        "phone_number": "+12025551234",
        "alert_level": 3,
        "spo2": 85,
        "heart_rate": 120,
        "breathing_rate": 28,
        "peak_flow": 250
    }
    """
    try:
        phone_number = request.data.get('phone_number')
        alert_level = request.data.get('alert_level')
        
        if not phone_number or alert_level is None:
            return Response(
                {'error': 'Missing required fields: phone_number, alert_level'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Extract reading data
        reading_data = {
            'spo2': request.data.get('spo2', 'N/A'),
            'heart_rate': request.data.get('heart_rate', 'N/A'),
            'breathing_rate': request.data.get('breathing_rate', 'N/A'),
            'peak_flow': request.data.get('peak_flow', 'N/A'),
        }
        
        # Send emergency alert
        success = SMSService.send_emergency_alert(phone_number, alert_level, reading_data)
        
        if success:
            return Response(
                {
                    'success': True,
                    'message': f'Emergency alert SMS sent to {phone_number}',
                    'alert_level': alert_level
                },
                status=status.HTTP_200_OK
            )
        else:
            return Response(
                {'success': False, 'message': 'Failed to send emergency alert'},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
            
    except Exception as e:
        logger.error(f"Error in send_emergency_alert: {str(e)}")
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
