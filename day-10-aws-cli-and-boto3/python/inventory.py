"""inventory.py: list EC2 instances, S3 buckets and untagged resources across regions.

Read-only. Uses whatever credentials the AWS CLI uses (for example AWS_PROFILE=aws30).

    python3 inventory.py                 # all enabled regions
    python3 inventory.py --regions ap-south-1 us-east-1
    python3 inventory.py --tag project=aws-30-days
"""
import argparse
import sys

import boto3
from botocore.exceptions import ClientError, NoCredentialsError


def enabled_regions(session):
    ec2 = session.client("ec2", region_name="us-east-1")
    resp = ec2.describe_regions(AllRegions=False)
    return sorted(r["RegionName"] for r in resp["Regions"])


def instances(session, region, tag_key=None, tag_value=None):
    ec2 = session.client("ec2", region_name=region)
    filters = [{"Name": "instance-state-name", "Values": ["pending", "running", "stopping", "stopped"]}]
    if tag_key:
        filters.append({"Name": f"tag:{tag_key}", "Values": [tag_value]})
    paginator = ec2.get_paginator("describe_instances")
    for page in paginator.paginate(Filters=filters):
        for reservation in page["Reservations"]:
            for inst in reservation["Instances"]:
                tags = {t["Key"]: t["Value"] for t in inst.get("Tags", [])}
                yield {
                    "region": region,
                    "id": inst["InstanceId"],
                    "type": inst["InstanceType"],
                    "state": inst["State"]["Name"],
                    "name": tags.get("Name", "-"),
                    "tagged": bool(tags),
                }


def buckets(session):
    s3 = session.client("s3")
    for b in s3.list_buckets()["Buckets"]:
        try:
            loc = s3.get_bucket_location(Bucket=b["Name"])["LocationConstraint"] or "us-east-1"
        except ClientError:
            loc = "unknown"
        yield {"name": b["Name"], "region": loc}


def main():
    parser = argparse.ArgumentParser(description="Read-only AWS inventory")
    parser.add_argument("--regions", nargs="*", help="regions to scan (default: all enabled)")
    parser.add_argument("--tag", help="only instances with this tag, as key=value")
    args = parser.parse_args()

    tag_key = tag_value = None
    if args.tag:
        tag_key, _, tag_value = args.tag.partition("=")

    session = boto3.Session()
    try:
        regions = args.regions or enabled_regions(session)
    except NoCredentialsError:
        sys.exit("No credentials. Run: aws sso login")

    untagged = 0
    print(f"{'REGION':<16}{'INSTANCE':<22}{'TYPE':<12}{'STATE':<10}NAME")
    for region in regions:
        for i in instances(session, region, tag_key, tag_value):
            print(f"{i['region']:<16}{i['id']:<22}{i['type']:<12}{i['state']:<10}{i['name']}")
            untagged += 0 if i["tagged"] else 1

    print("\nBUCKETS")
    for b in buckets(session):
        print(f"  {b['name']} ({b['region']})")

    if untagged:
        print(f"\nWARNING: {untagged} instance(s) have no tags.")


if __name__ == "__main__":
    main()
