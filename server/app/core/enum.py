from enum import Enum


class User_Role(str, Enum):
    USER = "user"
    ADMIN = "admin"


class User_Status(str, Enum):
    ACTIVE = "active"
    SUSPENDED = "suspended"
    PENDING = "pending"
    DELETED = "deleted"


class Device_Platform(str, Enum):
    IOS = "ios"
    ANDROID = "android"
    WEB = "web"


class Currency_Type(str, Enum):
    USD = "USD"
    EUR = "EUR"
    KHR = "KHR"


class Account_Type(str, Enum):
    CASH = "cash"
    BANK = "bank"
    CREDIT_CARD = "credit_card"
    WALLET = "wallet"
    OTHER = "other"


class Category_Type(str, Enum):
    INCOME = "income"
    EXPENSE = "expense"
    TRANSFER = "transfer"


class Transaction_Type(str, Enum):
    INCOME = "income"
    EXPENSE = "expense"
    TRANSFER = "transfer"


class Transaction_Status(str, Enum):
    PENDING = "pending"
    COMPLETED = "completed"
    FAILED = "failed"


class Transection_Type(str, Enum):
    INCOME = "income"
    EXPENSE = "expense"
    TRANSFER = "transfer"


class Transection_Status(str, Enum):
    PENDING = "pending"
    POSTED = "posted"
    FAILED = "failed"


class Transection_Payment_Method(str, Enum):
    CASH = "cash"
    CREDIT_CARD = "credit_card"
    DEBIT_CARD = "debit_card"
    BANK_TRANSFER = "bank_transfer"
    MOBILE_MONEY = "mobile_money"
    OTHER = "other"


class Budget_period_type(str, Enum):
    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"


class Recurring_Frequency(str, Enum):
    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"


class Goal_Status(str, Enum):
    ACTIVE = "active"
    COMPLETED = "completed"
    PAUSED = "paused"
    CANCELLED = "cancelled"


class Theme_Type(str, Enum):
    LIGHT = "light"
    DARK = "dark"


class Language_Type(str, Enum):
    ENGLISH = "en"
    KHMER = "km"



class Bill_Frequency(str, Enum):
    ONCE = "once"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"


class Bill_Status(str, Enum):
    ACTIVE = "active"
    PAUSED = "paused"
    COMPLETED = "completed"
    CANCELLED = "cancelled"


class Bill_Payment_Status(str, Enum):
    PENDING = "pending"
    SUCCESS = "success"
    FAILED = "failed"
    CANCELLED = "cancelled"