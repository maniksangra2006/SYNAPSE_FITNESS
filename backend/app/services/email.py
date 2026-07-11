from fastapi_mail import FastMail, MessageSchema, ConnectionConfig, MessageType
from app.core.config import settings

conf = ConnectionConfig(
    MAIL_USERNAME=settings.SMTP_USER,
    MAIL_PASSWORD=settings.SMTP_PASS,
    MAIL_FROM=settings.SMTP_USER,
    MAIL_PORT=465,
    MAIL_SERVER="smtp.gmail.com",
    MAIL_STARTTLS=False,
    MAIL_SSL_TLS=True,
    USE_CREDENTIALS=True,
    VALIDATE_CERTS=True
)

fast_mail = FastMail(conf)

async def send_otp_email(email_to: str, otp: str):
    html = f"""
    <div style="background-color: #0F1210; color: white; padding: 30px; font-family: monospace; border: 2px solid #39FF14; border-radius: 10px;">
        <h2 style="color: #39FF14;">SYNAPSE NEURAL NETWORK</h2>
        <p style="color: #cccccc;">A neural access key has been requested for this email.</p>
        <h1 style="color: #39FF14; letter-spacing: 5px;">{otp}</h1>
        <p style="color: #cccccc;">This key is valid for the next 10 minutes. Do not share it with any unauthorized entities.</p>
        <hr style="border-color: #39FF14;" />
        <small style="color: #555555;">SYSTEM_STATUS: OPTIMAL</small>
    </div>
    """

    message = MessageSchema(
        subject="Your Synapse Access Key (OTP)",
        recipients=[email_to],
        body=html,
        subtype=MessageType.html
    )

    await fast_mail.send_message(message)
