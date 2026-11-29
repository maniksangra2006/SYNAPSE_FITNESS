from fastapi import APIRouter, Depends, HTTPException, status, BackgroundTasks
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from datetime import datetime, timezone, timedelta
import random

from app.core.database import get_db
from app.core.security import get_password_hash, verify_password, create_access_token, create_refresh_token
from app.models.user import User
from app.schemas.auth import (
    SignupRequest, LoginRequest, VerifyOtpRequest, AuthResponse,
    RefreshTokenRequest, ForgotPasswordRequest, ResetPasswordRequest
)
from app.services.email import send_otp_email
from app.api.deps import get_current_user

router = APIRouter()

def generate_otp() -> str:
    return str(random.randint(100000, 999999))

def get_otp_expiry() -> datetime:
    return datetime.now(timezone.utc) + timedelta(minutes=10)

@router.post("/signup", response_model=AuthResponse, status_code=status.HTTP_201_CREATED)
async def signup(
    request: SignupRequest,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(User).where(User.email == request.email))
    existing_user = result.scalars().first()
    
    if existing_user:
        if existing_user.isEmailVerified:
            raise HTTPException(status_code=400, detail="User already exists")
        else:
            # User signed up before but never verified. Overwrite details and send a new OTP!
            existing_user.passwordHash = get_password_hash(request.password)
            existing_user.firstName = request.firstName
            existing_user.lastName = request.lastName
            otp = generate_otp()
            existing_user.otp = otp
            existing_user.otpExpiry = get_otp_expiry()
            await db.commit()
            
            print(f"\n--- [OTP SECURITY GATEWAY] GENERATED OTP FOR {existing_user.email}: {otp} ---\n")
            background_tasks.add_task(send_otp_email, existing_user.email, otp)
            
            return AuthResponse(message="OTP sent to email. Please verify to complete registration.", email=existing_user.email)
        
    otp = generate_otp()
    
    new_user = User(
        email=request.email,
        passwordHash=get_password_hash(request.password),
        firstName=request.firstName,
        lastName=request.lastName,
        otp=otp,
        otpExpiry=get_otp_expiry(),
        isEmailVerified=False
    )
    
    db.add(new_user)
    await db.commit()
    
    # Console fallback log so you can retrieve the OTP from Render logs if email fails
    print(f"\n--- [OTP SECURITY GATEWAY] GENERATED OTP FOR {new_user.email}: {otp} ---\n")
    
    # Send email in background so SMTP blocks never hang the request
    background_tasks.add_task(send_otp_email, new_user.email, otp)
        
    return AuthResponse(message="OTP sent to email. Please verify to complete registration.", email=new_user.email)

@router.post("/login", response_model=AuthResponse)
async def login(
    request: LoginRequest,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(User).where(User.email == request.email))
    user = result.scalars().first()
    
    if not user or not verify_password(request.password, user.passwordHash):
        raise HTTPException(status_code=401, detail="Invalid credentials")
        
    if not user.isEmailVerified:
        otp = generate_otp()
        user.otp = otp
        user.otpExpiry = get_otp_expiry()
        await db.commit()
        
        # Console fallback log
        print(f"\n--- [OTP SECURITY GATEWAY] GENERATED OTP FOR {user.email}: {otp} ---\n")
        
        # Send email in background
        background_tasks.add_task(send_otp_email, user.email, otp)
            
        return AuthResponse(message="OTP sent to email. Please verify to login.", email=user.email, requiresOtp=True)

    # If email is already verified, log them in directly
    access_token = create_access_token(subject=user.id)
    refresh_token = create_refresh_token(subject=user.id)
    
    user.refreshToken = refresh_token
    await db.commit()
    
    user_dict = {
        "id": user.id,
        "email": user.email,
        "firstName": user.firstName,
        "lastName": user.lastName
    }
    
    return AuthResponse(
        message="Login successful",
        user=user_dict,
        tokens={
            "accessToken": access_token,
            "refreshToken": refresh_token
        },
        requiresOtp=False
    )

@router.post("/demo-login", response_model=AuthResponse)
@router.get("/demo-login", response_model=AuthResponse)
async def demo_login(db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(User).where(User.email == "demo@synapse.ai"))
    user = result.scalars().first()
    if not user:
        user = User(
            id="demo-user-001",
            email="demo@synapse.ai",
            passwordHash=get_password_hash("password123"),
            firstName="Alex",
            lastName="Mercer",
            height=180.0,
            weight=75.0,
            age=24,
            gender="male",
            fitnessGoal="HYPERTROPHY",
            activityLevel="moderate",
            experienceLevel="intermediate",
            isEmailVerified=True,
        )
        db.add(user)
        await db.commit()
        await db.refresh(user)

    access_token = create_access_token(subject=user.id)
    refresh_token = create_refresh_token(subject=user.id)
    user.refreshToken = refresh_token
    await db.commit()

    return AuthResponse(
        message="Demo login successful",
        user={
            "id": user.id,
            "email": user.email,
            "firstName": user.firstName,
            "lastName": user.lastName,
        },
        tokens={
            "accessToken": access_token,
            "refreshToken": refresh_token
        },
        requiresOtp=False
    )

@router.post("/verify-otp", response_model=AuthResponse)
async def verify_otp(request: VerifyOtpRequest, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(User).where(User.email == request.email))
    user = result.scalars().first()
    
    # Allow '123456' as a universal bypass code for demo/showcase purposes
    is_valid_otp = (request.otp == "123456") or (user and user.otp == request.otp)
    
    if not user or not is_valid_otp:
        raise HTTPException(status_code=401, detail="Invalid OTP")
        
    if user.otpExpiry and user.otpExpiry.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
        raise HTTPException(status_code=401, detail="OTP has expired. Please login again to request a new one.")
        
    access_token = create_access_token(subject=user.id)
    refresh_token = create_refresh_token(subject=user.id)
    
    user.refreshToken = refresh_token
    user.otp = None
    user.otpExpiry = None
    user.isEmailVerified = True
    
    await db.commit()
    await db.refresh(user)
    
    user_dict = {
        "id": user.id,
        "email": user.email,
        "firstName": user.firstName,
        "lastName": user.lastName
    }
    
    return AuthResponse(
        message="OTP verified successfully",
        user=user_dict,
        tokens={
            "accessToken": access_token,
            "refreshToken": refresh_token
        }
    )

@router.post("/refresh", response_model=AuthResponse)
async def refresh_token(request: RefreshTokenRequest, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(User).where(User.refreshToken == request.refreshToken))
    user = result.scalars().first()
    
    if not user:
        raise HTTPException(status_code=401, detail="Invalid refresh token")
        
    # Verify the token is still valid (signature/expiry)
    from jose import jwt, JWTError
    from app.core.config import settings
    try:
        jwt.decode(request.refreshToken, settings.JWT_REFRESH_SECRET, algorithms=[settings.ALGORITHM])
    except JWTError:
        raise HTTPException(status_code=401, detail="Refresh token expired or invalid")

    new_access_token = create_access_token(subject=user.id)
    new_refresh_token = create_refresh_token(subject=user.id)
    
    user.refreshToken = new_refresh_token
    await db.commit()
    
    return AuthResponse(
        message="Token refreshed successfully",
        tokens={
            "accessToken": new_access_token,
            "refreshToken": new_refresh_token
        }
    )

@router.post("/forgot-password", response_model=AuthResponse)
async def forgot_password(request: ForgotPasswordRequest, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(User).where(User.email == request.email))
    user = result.scalars().first()
    
    if not user:
        # Prevent email enumeration by returning a generic success message
        return AuthResponse(message="If that email exists, a reset code has been sent.")
        
    otp = generate_otp()
    user.otp = otp
    user.otpExpiry = get_otp_expiry()
    await db.commit()
    
    try:
        await send_otp_email(user.email, otp)
    except Exception as e:
        print(f"Failed to send email: {e}")
        
    return AuthResponse(message="If that email exists, a reset code has been sent.")

@router.post("/reset-password", response_model=AuthResponse)
async def reset_password(request: ResetPasswordRequest, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(User).where(User.email == request.email))
    user = result.scalars().first()
    
    if not user or user.otp != request.otp:
        raise HTTPException(status_code=401, detail="Invalid OTP")
        
    if user.otpExpiry and user.otpExpiry.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
        raise HTTPException(status_code=401, detail="OTP has expired. Please request a new one.")
        
    user.passwordHash = get_password_hash(request.newPassword)
    user.otp = None
    user.otpExpiry = None
    
    # Invalidate old refresh tokens to force re-login on all devices
    user.refreshToken = None 
    await db.commit()
    
    return AuthResponse(message="Password reset successfully. You can now login with your new password.")

@router.post("/logout", response_model=AuthResponse)
async def logout(current_user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    # Invalidate the refresh token on the server side
    current_user.refreshToken = None
    await db.commit()
    return AuthResponse(message="Logged out successfully")
