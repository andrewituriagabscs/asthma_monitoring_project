# backend/api/email_service.py
from django.core.mail import send_mail
from django.conf import settings
import logging

logger = logging.getLogger(__name__)

class EmailService:
    """Email service for sending OTP and notifications"""
    
    FROM_EMAIL = settings.EMAIL_HOST_USER or 'asthma_monitoring@example.com'
    
    @staticmethod
    def send_otp_email(email: str, name: str, otp: str) -> bool:
        """
        Send OTP email to user
        
        Args:
            email: User email address
            name: User name/username
            otp: 6-digit OTP code
            
        Returns:
            True if email sent successfully, False otherwise
        """
        try:
            subject = '🔐 Asthma Monitoring - Your OTP Code'
            
            message = f"""
Hello {name},

Your One-Time Password (OTP) for Asthma Monitoring registration is:

🔑 {otp}

This code will expire in 10 minutes.

⚠️ Never share this code with anyone. We will never ask for it.

If you didn't request this code, please ignore this email.

Best regards,
Asthma Monitoring Team
            """
            
            html_message = f"""
<html>
<body style="font-family: Arial, sans-serif;">
    <div style="max-width: 500px; margin: 0 auto; padding: 20px;">
        <h2 style="color: #4CAF50;">🔐 Asthma Monitoring - OTP Code</h2>
        
        <p>Hello <strong>{name}</strong>,</p>
        
        <p>Your One-Time Password (OTP) for registration is:</p>
        
        <div style="background-color: #f5f5f5; padding: 20px; border-radius: 5px; text-align: center; margin: 20px 0;">
            <h1 style="color: #2196F3; letter-spacing: 5px; margin: 0;">{otp}</h1>
        </div>
        
        <p style="color: #ff9800;">⏰ This code will expire in 10 minutes.</p>
        
        <hr style="border: none; border-top: 1px solid #ddd; margin: 30px 0;">
        
        <p style="color: #f44336; font-weight: bold;">⚠️ Never share this code with anyone.</p>
        <p>We will never ask for it via email or phone.</p>
        
        <p>If you didn't request this code, please ignore this email.</p>
        
        <hr style="border: none; border-top: 1px solid #ddd; margin: 30px 0;">
        
        <p style="color: #999; font-size: 12px;">
            Asthma Monitoring Team<br>
            <em>Real-time respiratory health monitoring</em>
        </p>
    </div>
</body>
</html>
            """
            
            # Send email
            send_mail(
                subject=subject,
                message=message,
                from_email=EmailService.FROM_EMAIL,
                recipient_list=[email],
                html_message=html_message,
                fail_silently=False,
            )
            
            logger.info(f'✅ OTP email sent to {email}')
            return True
            
        except Exception as e:
            logger.error(f'❌ Failed to send OTP email to {email}: {str(e)}')
            return False
    
    @staticmethod
    def send_welcome_email(email: str, name: str) -> bool:
        """Send welcome email after successful registration"""
        try:
            subject = '👋 Welcome to Asthma Monitoring!'
            
            message = f"""
Hello {name},

Welcome to Asthma Monitoring! Your account has been created successfully.

You can now log in and start monitoring your respiratory health.

Features:
- Real-time sensor monitoring (O2, heart rate, respiratory rate)
- Instant alerts for concerning readings
- Emergency notifications
- Historical data tracking
- Multi-device support

Get started:
1. Log in to your account
2. Connect your ESP32 sensor device
3. Set up emergency contacts
4. Start monitoring

If you have any questions, feel free to contact us.

Best regards,
Asthma Monitoring Team
            """
            
            html_message = f"""
<html>
<body style="font-family: Arial, sans-serif;">
    <div style="max-width: 500px; margin: 0 auto; padding: 20px;">
        <h2 style="color: #4CAF50;">👋 Welcome to Asthma Monitoring!</h2>
        
        <p>Hello <strong>{name}</strong>,</p>
        
        <p>Your account has been created successfully. 🎉</p>
        
        <h3 style="color: #2196F3;">Available Features:</h3>
        <ul>
            <li>✅ Real-time sensor monitoring (O2, heart rate, respiratory rate)</li>
            <li>✅ Instant alerts for concerning readings</li>
            <li>✅ Emergency notifications</li>
            <li>✅ Historical data tracking</li>
            <li>✅ Multi-device support</li>
        </ul>
        
        <h3 style="color: #2196F3;">Get Started:</h3>
        <ol>
            <li>Log in to your account</li>
            <li>Connect your ESP32 sensor device</li>
            <li>Set up emergency contacts</li>
            <li>Start monitoring</li>
        </ol>
        
        <p style="margin-top: 30px;">If you have any questions, feel free to contact us.</p>
        
        <hr style="border: none; border-top: 1px solid #ddd; margin: 30px 0;">
        
        <p style="color: #999; font-size: 12px;">
            Asthma Monitoring Team<br>
            <em>Real-time respiratory health monitoring</em>
        </p>
    </div>
</body>
</html>
            """
            
            send_mail(
                subject=subject,
                message=message,
                from_email=EmailService.FROM_EMAIL,
                recipient_list=[email],
                html_message=html_message,
                fail_silently=False,
            )
            
            logger.info(f'✅ Welcome email sent to {email}')
            return True
            
        except Exception as e:
            logger.error(f'❌ Failed to send welcome email to {email}: {str(e)}')
            return False
    
    @staticmethod
    def send_emergency_alert_email(email: str, name: str, alert_level: int, 
                                   sensor_data: dict, emergency_contact: dict) -> bool:
        """Send emergency alert email"""
        try:
            level_map = {1: '🟢 GREEN', 2: '🟡 YELLOW', 3: '🔴 RED'}
            level_text = level_map.get(alert_level, f'Level {alert_level}')
            
            subject = f'⚠️ URGENT: {level_text} - Asthma Monitoring Alert'
            
            message = f"""
ALERT: Asthma Status Change Detected

User: {name}
Alert Level: {level_text}
Time: {sensor_data.get('timestamp', 'N/A')}

Current Readings:
- O2 Level: {sensor_data.get('spo2', 'N/A')}%
- Heart Rate: {sensor_data.get('heart_rate', 'N/A')} bpm
- Respiratory Rate: {sensor_data.get('breathing_rate', 'N/A')} breaths/min
- Peak Flow: {sensor_data.get('peak_flow', 'N/A')} L/min

Emergency Contact: {emergency_contact.get('name', 'N/A')}
Phone: {emergency_contact.get('phone', 'N/A')}

Please check on the user or take appropriate action.
            """
            
            html_message = f"""
<html>
<body style="font-family: Arial, sans-serif;">
    <div style="max-width: 500px; margin: 0 auto; padding: 20px;">
        <h2 style="color: #f44336;">⚠️ URGENT: {level_text} - Asthma Alert</h2>
        
        <p><strong>{name}</strong> has triggered an asthma monitoring alert.</p>
        
        <div style="background-color: #fff3cd; padding: 15px; border-radius: 5px; margin: 20px 0; border-left: 4px solid #ffc107;">
            <h3 style="margin-top: 0;">Current Readings:</h3>
            <ul>
                <li><strong>O2 Level:</strong> {sensor_data.get('spo2', 'N/A')}%</li>
                <li><strong>Heart Rate:</strong> {sensor_data.get('heart_rate', 'N/A')} bpm</li>
                <li><strong>Respiratory Rate:</strong> {sensor_data.get('breathing_rate', 'N/A')} breaths/min</li>
                <li><strong>Peak Flow:</strong> {sensor_data.get('peak_flow', 'N/A')} L/min</li>
            </ul>
        </div>
        
        <p><strong>Emergency Contact:</strong><br>
        Name: {emergency_contact.get('name', 'N/A')}<br>
        Phone: {emergency_contact.get('phone', 'N/A')}</p>
        
        <p style="color: #f44336; font-weight: bold;">Please check on the user or take appropriate action.</p>
    </div>
</body>
</html>
            """
            
            send_mail(
                subject=subject,
                message=message,
                from_email=EmailService.FROM_EMAIL,
                recipient_list=[email],
                html_message=html_message,
                fail_silently=False,
            )
            
            logger.info(f'✅ Emergency alert sent to {email}')
            return True
            
        except Exception as e:
            logger.error(f'❌ Failed to send emergency alert to {email}: {str(e)}')
            return False
