from fastapi import APIRouter

from app.api.v1 import (
    accounts,
    admin,
    auth,
    bill_payments,
    bills,
    budget_categories,
    budgets,
    categories,
    currencies,
    devices,
    goal_contributions,
    goals,
    merchants,
    recurring_transections,
    tags,
    transaction_attachments,
    transaction_receipts,
    transaction_tags,
    transections,
    user_avatars,
    user_settings,
    users,
)

api_router = APIRouter()
api_router.include_router(auth.router)
api_router.include_router(admin.router)
api_router.include_router(users.router)
api_router.include_router(budgets.router)
api_router.include_router(accounts.router)
api_router.include_router(categories.router)
api_router.include_router(budget_categories.router)
api_router.include_router(currencies.router)
api_router.include_router(devices.router)
api_router.include_router(goals.router)
api_router.include_router(goal_contributions.router)
api_router.include_router(tags.router)
api_router.include_router(transections.router)
api_router.include_router(recurring_transections.router)
api_router.include_router(transaction_tags.router)
api_router.include_router(transaction_attachments.router)
api_router.include_router(transaction_receipts.router)
api_router.include_router(merchants.router)
api_router.include_router(bills.router)
api_router.include_router(bill_payments.router)
api_router.include_router(user_avatars.router)
api_router.include_router(user_settings.router)

__all__ = ["api_router"]
