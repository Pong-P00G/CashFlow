from sqlalchemy import BigInteger, Column, ForeignKey, Text
from sqlalchemy.orm import relationship

from app.core.base import Base


class User_Avatar(Base):
    __tablename__ = "user_avatars"

    avatar_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), unique=True, index=True)
    url = Column(Text, nullable=False)

    user = relationship("User", back_populates="avatar")
