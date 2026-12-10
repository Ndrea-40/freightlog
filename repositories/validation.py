"""
The following functions provide basic format checks
"""


def license_error(license_number):
    """Return an error message if the licence number has a wrong format, or None if it is fine."""

    if len(license_number) < 5:
        return "License number is too short (at least 5 characters)"

    if len(license_number) > 20:
        return "License number is too long (at most 20 characters)"

    if not license_number.replace("-", "").isalnum():
        return "License number can contain only letters, digits and hyphens"

    return None


def phone_error(phone):
    """Return an error message if the phone number has a wrong format, or None if it is fine"""
    if phone is None:
        return None

    digits = phone.replace(" ", "").replace("+", "").replace("-", "")

    if not digits.isdigit():
        return "Phone number can contain only digits, spaces, + and -"

    if len(digits) < 6:
        return "Phone number is too short (at least 6 digits)"

    if len(digits) > 15:
        return "Phone number is too long (at most 15 digits)"

    return None


def email_error(email):
    """Return an error message if the email has a wrong format, or None if it is fine."""
    if email is None:
        return None

    if " " in email:
        return "Email cannot contain spaces"

    email_at = email.count("@")
    if email_at != 1:
        return "Email must contain exactly one '@'"

    email_split_at = email.split("@")
    if any(x == " " or x == "" for x in email_split_at):
        return "Email name cannot be empty"

    email_split_dot = email_split_at[1].split(".")
    if not "." in email_split_at[1] or any(
        x == "" or x == " " for x in email_split_dot
    ):
        return "Email domain has incorrect format"

    return None
