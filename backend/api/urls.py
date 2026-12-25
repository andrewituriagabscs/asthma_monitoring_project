"""
API URLs for asthma_monitoring
"""
from django.urls import path
from api.views.email_views import (
    send_otp_email,
    send_welcome_email,
    send_emergency_alert,
)
from api.views.sms_views import (
    send_sms,
    send_emergency_alert as send_sms_emergency_alert,
)

app_name = 'api'

urlpatterns = [
    # Email endpoints
    path('send-otp-email/', send_otp_email, name='send_otp_email'),
    path('send-welcome-email/', send_welcome_email, name='send_welcome_email'),
    path('send-emergency-alert/', send_emergency_alert, name='send_emergency_alert'),
    
    # SMS endpoints
    path('send-sms/', send_sms, name='send_sms'),
    path('send-sms-emergency/', send_sms_emergency_alert, name='send_sms_emergency'),
]
