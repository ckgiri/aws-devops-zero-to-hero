"""stop_tagged_instances.py: stop running instances that carry a given tag.

Dry run by default. Pass --apply to really stop them.

    python3 stop_tagged_instances.py --tag project=aws-30-days
    python3 stop_tagged_instances.py --tag project=aws-30-days --apply
"""
import argparse
import os

import boto3


def find_running(ec2, key, value):
    paginator = ec2.get_paginator("describe_instances")
    pages = paginator.paginate(Filters=[
        {"Name": f"tag:{key}", "Values": [value]},
        {"Name": "instance-state-name", "Values": ["running"]},
    ])
    return [i["InstanceId"] for p in pages for r in p["Reservations"] for i in r["Instances"]]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--tag", required=True, help="key=value")
    parser.add_argument("--region", default=os.environ.get("AWS_REGION"))
    parser.add_argument("--apply", action="store_true", help="really stop the instances")
    args = parser.parse_args()

    key, _, value = args.tag.partition("=")
    ec2 = boto3.client("ec2", region_name=args.region)
    ids = find_running(ec2, key, value)

    if not ids:
        print("No running instances with that tag.")
        return
    print(("Stopping: " if args.apply else "Would stop (dry run): ") + " ".join(ids))
    if args.apply:
        ec2.stop_instances(InstanceIds=ids)


if __name__ == "__main__":
    main()
