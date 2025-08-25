{
    "version": "${config_version}",
    "supportedCurrencies": ["USD", "JPY", "CAD", "AUD", "CNY", "EUR", "GBP", "CHF", "SEK", "NOK", "DKK", "PLN", "CZK", "HUF", "RON", "UAH", "BYN", "RUB"],
    "defaultCategoryGroups": [
        {
            "name": "Food & Restaurants",
            "color": 16744448
        },
        {
            "name": "Transportation",
            "color": 3447003
        },
        {
            "name": "Shopping",
            "color": 15158332
        },
        {
            "name": "Entertainment",
            "color": 10181046
        },
        {
            "name": "Bills & Utilities",
            "color": 15105570
        },
        {
            "name": "Healthcare",
            "color": 5763719
        }
    ],
    "endpoints": {
        "transactions": "https://api-ahorro-transactions-${env}.${domain_name}",
        "budgets": "https://api-ahorro-budgets-${env}.${domain_name}",
        "users": "https://api-ahorro-users-${env}.${domain_name}"
    }
}
