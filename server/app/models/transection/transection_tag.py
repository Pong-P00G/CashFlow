from sqlalchemy import BigInteger, Column, ForeignKey

from app.core.base import Base


class Transaction_Tag(Base):
    __tablename__ = "transaction_tags"

    transaction_tag_id = Column(BigInteger, primary_key=True, index=True)

    transaction_id = Column(
        BigInteger,
        ForeignKey("transections.transection_id", ondelete="CASCADE"),
        nullable=False,
    )

    tag_id = Column(
        BigInteger,
        ForeignKey("tags.tag_id", ondelete="CASCADE"),
        nullable=False,
    )
