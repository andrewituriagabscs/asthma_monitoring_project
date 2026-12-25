# backend/api/sms_service.py
import logging
import json
from django.conf import settings

logger = logging.getLogger(__name__)

class SMSService:
    """SMS service for sending emergency alerts via AWS SNS or other providers"""
    
    @staticmethod
    def send_sms(phone_number: str, message: str) -> bool:
        """
        Send SMS to phone number
        
        Args:
            phone_number: Recipient phone number (with country code, e.g., +1234567890)
            message: SMS message text
            
        Returns:
            True if SMS sent successfully, False otherwise
        """
        try:
            if not phone_number or not message:
                logger.error("Phone number or message is empty")
                return False
            
            # Try AWS SNS first (if configured)
            try:
                return SMSService._send_via_aws_sns(phone_number, message)
            except Exception as aws_error:
                logger.warning(f"AWS SNS failed: {aws_error}. Falling back to mock send.")
                return SMSService._mock_send(phone_number, message)
                
        except Exception as e:
            logger.error(f"Error sending SMS: {str(e)}")
            return False
    
    @staticmethod
    def send_emergency_alert(phone_number: str, alert_level: int, reading_data: dict) -> bool:
        """
        Send emergency alert SMS
        
        Args:
            phone_number: Recipient phone number
            alert_level: 1=Green, 2=Yellow, 3=Red
            reading_data: Dict with spo2, heart_rate, breathing_rate, peak_flow
            
        Returns:
            True if SMS sent successfully, False otherwise
        """
        try:
            message = SMSService._generate_alert_message(alert_level, reading_data)
            return SMSService.send_sms(phone_number, message)
        except Exception as e:
            logger.error(f"Error sending emergency alert: {str(e)}")
            return False
    
    @staticmethod
    def _generate_alert_message(alert_level: int, reading_data: dict) -> str:
        """Generate alert message based on level and readings"""
        spo2 = reading_data.get('spo2', 'N/A')
        heart_rate = reading_data.get('heart_rate', 'N/A')
        breathing_rate = reading_data.get('breathing_rate', 'N/A')
        peak_flow = reading_data.get('peak_flow', 'N/A')
        
        if alert_level == 3:  # Red Alert
            return (
                f"🚨🚨 ASTHMA EMERGENCY ALERT 🚨🚨\n"
                f"CRITICAL READINGS DETECTED:\n"
                f"• O2: {spo2}%\n"
                f"• Heart Rate: {heart_rate} bpm\n"
                f"• Breathing: {breathing_rate} breaths/min\n"
                f"• Peak Flow: {peak_flow} L/min\n\n"
                f"⚠️ IMMEDIATE ACTION REQUIRED:\n"
                f"1. Call 911 or Emergency Services NOW\n"
                f"2. Use rescue inhaler if available\n"
                f"3. Sit upright and stay calm\n"
                f"4. Wait for emergency services"
            )
        elif alert_level == 2:  # Yellow Alert
            return (
                f"⚠️ ASTHMA WARNING ALERT ⚠️\n"
                f"Warning signs detected:\n"
                f"• O2: {spo2}%\n"
                f"• Heart Rate: {heart_rate} bpm\n"
                f"• Breathing: {breathing_rate} breaths/min\n"
                f"• Peak Flow: {peak_flow} L/min\n\n"
                f"Status: Monitor closely and consider contacting doctor."
            )
        else:  # Green Alert
            return (
                f"✅ Asthma Well-Controlled\n"
                f"Current readings are normal.\n"
                f"Keep up the good health monitoring!"
            )
    
    @staticmethod
    def _send_via_aws_sns(phone_number: str, message: str) -> bool:
        """
        Send SMS via AWS SNS
        
        Requires AWS credentials in environment or Django settings:
        - AWS_ACCESS_KEY_ID
        - AWS_SECRET_ACCESS_KEY
        - AWS_SNS_REGION (default: us-east-1)
        """
        try:
            import boto3
            
            # Get AWS credentials from settings
            aws_access_key = getattr(settings, 'AWS_ACCESS_KEY_ID', None)
            aws_secret_key = getattr(settings, 'AWS_SECRET_ACCESS_KEY', None)
            aws_region = getattr(settings, 'AWS_SNS_REGION', 'us-east-1')
            
            if not aws_access_key or not aws_secret_key:
                logger.warning("AWS credentials not configured")
                return False
            
            # Create SNS client
            sns_client = boto3.client(
                'sns',
                region_name=aws_region,
                aws_access_key_id=aws_access_key,
                aws_secret_access_key=aws_secret_key
            )
            
            # Send SMS
            response = sns_client.publish(
                PhoneNumber=phone_number,
                Message=message,
                MessageAttributes={
                    'AWS.SNS.SMS.SenderID': {
                        'DataType': 'String',
                        'StringValue': 'AsthmaCare'
                    },
                    'AWS.SNS.SMS.SMSType': {
                        'DataType': 'String',
                        'StringValue': 'Transactional'
                    }
                }
            )
            
            logger.info(f"SMS sent via AWS SNS. MessageId: {response['MessageId']}")
            return True
            
        except ImportError:
            logger.warning("boto3 not installed. SMS via AWS SNS not available.")
            return False
        except Exception as e:
            logger.error(f"AWS SNS error: {str(e)}")
            return False
    
    @staticmethod
    def _mock_send(phone_number: str, message: str) -> bool:
        """Mock SMS sending for development/testing"""
        try:
            log_message = {
                'type': 'SMS_ALERT',
                'phone': phone_number,
                'message': message,
                'status': 'MOCKED'
            }
            logger.info(f"MOCK SMS: {json.dumps(log_message, indent=2)}")
            print(f"\n{'='*60}")
            print(f"📱 MOCK SMS ALERT")
            print(f"{'='*60}")
            print(f"To: {phone_number}")
            print(f"\n{message}")
            print(f"{'='*60}\n")
            return True
        except Exception as e:
            logger.error(f"Mock SMS error: {str(e)}")
            return False
