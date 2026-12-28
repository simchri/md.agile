#!/usr/bin/env python3
# Validates the "email" field of a form. See form_validation_scripts.md.
import json
import sys


def email_problem(email):
    """Returns a message describing what is wrong, or None if it looks fine."""
    if email == "":
        return "email address is missing"
    if " " in email:
        return "email address must not contain spaces"

    # Exactly one "@" separates the local part from the domain.
    if email.count("@") != 1:
        return "email address must contain exactly one '@'"
    local, domain = email.split("@")

    if local == "":
        return "nothing before the '@'"
    if domain == "":
        return "nothing after the '@'"

    # The domain needs at least one dot ("example.com"), and no empty
    # labels ("example..com", ".example.com", "example.com.").
    labels = domain.split(".")
    if len(labels) < 2:
        return "domain must contain a '.' (e.g. example.com)"
    if "" in labels:
        return "domain must not have empty parts around a '.'"
    return None


# The script receives the form's data as JSON on stdin.
data = json.load(sys.stdin)
email = data["fields"].get("email", "").strip()

problem = email_problem(email)
if problem is None:
    result = {"valid": True}
else:
    # "field" ties the error to the Email line in the task file.
    result = {"valid": False, "errors": [{"field": "email", "message": problem}]}

# A script that ran properly always prints the verdict and exits 0,
# even when the form is invalid.
print(json.dumps(result))
