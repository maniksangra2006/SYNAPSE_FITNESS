from pydantic import BaseModel, EmailStr
from typing import Optional

class SignupRequest(BaseModel):
    email: EmailStr
    password: str
    firstName: Optional[str] = None
    lastName: Optional[str] = None

class LoginRequest(BaseModel):
    email: EmailStr
    password: str

class VerifyOtpRequest(BaseModel):
    email: EmailStr
    otp: str

class TokenResponse(BaseModel):
    accessToken: str
    refreshToken: str

class RefreshTokenRequest(BaseModel):
    refreshToken: str

class ForgotPasswordRequest(BaseModel):
    email: EmailStr

class ResetPasswordRequest(BaseModel):
    email: EmailStr
    otp: str
    newPassword: str

class AuthTokens(BaseModel):
    tokens: TokenResponse

class AuthResponse(BaseModel):
    message: str
    email: Optional[EmailStr] = None
    user: Optional[dict] = None
    tokens: Optional[TokenResponse] = None
    requiresOtp: Optional[bool] = None
