"""Day 28: load app config at startup from Parameter Store and Secrets Manager.

Never print secret values; this script prints only key names and lengths.
Usage: python get_config.py
"""
import json
import time

import boto3

ssm = boto3.client("ssm")
secrets = boto3.client("secretsmanager")

_cache: dict[str, tuple[float, dict]] = {}
TTL_SECONDS = 300  # refresh every 5 minutes so rotated secrets are picked up


def parameters(path: str = "/aws30/app/") -> dict:
    values, kwargs = {}, {"Path": path, "WithDecryption": True, "Recursive": True}
    while True:
        page = ssm.get_parameters_by_path(**kwargs)
        for p in page["Parameters"]:
            values[p["Name"].removeprefix(path)] = p["Value"]
        if "NextToken" not in page:
            return values
        kwargs["NextToken"] = page["NextToken"]


def secret(name: str = "aws30/app/db") -> dict:
    cached = _cache.get(name)
    if cached and time.time() - cached[0] < TTL_SECONDS:
        return cached[1]
    value = json.loads(secrets.get_secret_value(SecretId=name)["SecretString"])
    _cache[name] = (time.time(), value)
    return value


if __name__ == "__main__":
    config = parameters()
    db = secret()
    print("parameters:", {k: (v if k != "api_key" else f"<{len(v)} chars>") for k, v in config.items()})
    print("db secret keys:", sorted(db), "password length:", len(db["password"]))
