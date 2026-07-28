#!/usr/bin/env bash
# create-vpc.sh: build a two-zone VPC with public and private subnets.
# Writes all IDs to vpc-ids.env for cleanup.sh.
# Optional: WITH_NAT=yes adds one NAT gateway (billed hourly).
set -euo pipefail

REGION=${AWS_REGION:?set AWS_REGION, for example ap-south-1}
CIDR=10.20.0.0/16
TAGS='{Key=project,Value=aws-30-days}'
OUT=vpc-ids.env
: > "$OUT"

save() { echo "$1=$2" >> "$OUT"; echo "$1=$2"; }
tag()  { aws ec2 create-tags --resources "$1" --tags Key=Name,Value="$2" Key=project,Value=aws-30-days; }

AZ_A=$(aws ec2 describe-availability-zones --query "AvailabilityZones[0].ZoneName" --output text)
AZ_B=$(aws ec2 describe-availability-zones --query "AvailabilityZones[1].ZoneName" --output text)

VPC_ID=$(aws ec2 create-vpc --cidr-block $CIDR --query Vpc.VpcId --output text)
aws ec2 wait vpc-available --vpc-ids "$VPC_ID"
aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames
tag "$VPC_ID" aws30-vpc
save VPC_ID "$VPC_ID"

subnet() {  # name cidr az
  local id
  id=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$2" --availability-zone "$3" \
       --query Subnet.SubnetId --output text)
  tag "$id" "aws30-$1"
  echo "$id"
}
PUB_A=$(subnet public-a  10.20.0.0/24  "$AZ_A"); save PUB_A "$PUB_A"
PUB_B=$(subnet public-b  10.20.1.0/24  "$AZ_B"); save PUB_B "$PUB_B"
PRI_A=$(subnet private-a 10.20.10.0/24 "$AZ_A"); save PRI_A "$PRI_A"
PRI_B=$(subnet private-b 10.20.11.0/24 "$AZ_B"); save PRI_B "$PRI_B"

IGW_ID=$(aws ec2 create-internet-gateway --query InternetGateway.InternetGatewayId --output text)
aws ec2 attach-internet-gateway --vpc-id "$VPC_ID" --internet-gateway-id "$IGW_ID"
tag "$IGW_ID" aws30-igw
save IGW_ID "$IGW_ID"

PUB_RT=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --query RouteTable.RouteTableId --output text)
tag "$PUB_RT" aws30-public-rt
aws ec2 create-route --route-table-id "$PUB_RT" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" >/dev/null
aws ec2 associate-route-table --route-table-id "$PUB_RT" --subnet-id "$PUB_A" >/dev/null
aws ec2 associate-route-table --route-table-id "$PUB_RT" --subnet-id "$PUB_B" >/dev/null
save PUB_RT "$PUB_RT"

PRI_RT=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --query RouteTable.RouteTableId --output text)
tag "$PRI_RT" aws30-private-rt
aws ec2 associate-route-table --route-table-id "$PRI_RT" --subnet-id "$PRI_A" >/dev/null
aws ec2 associate-route-table --route-table-id "$PRI_RT" --subnet-id "$PRI_B" >/dev/null
save PRI_RT "$PRI_RT"

S3_EP=$(aws ec2 create-vpc-endpoint --vpc-id "$VPC_ID" --vpc-endpoint-type Gateway \
        --service-name "com.amazonaws.$REGION.s3" --route-table-ids "$PRI_RT" \
        --query VpcEndpoint.VpcEndpointId --output text)
tag "$S3_EP" aws30-s3-endpoint
save S3_EP "$S3_EP"

if [ "${WITH_NAT:-no}" = "yes" ]; then
  echo "Creating NAT gateway (billed hourly)..."
  EIP_ALLOC=$(aws ec2 allocate-address --domain vpc --query AllocationId --output text)
  tag "$EIP_ALLOC" aws30-nat-eip
  save EIP_ALLOC "$EIP_ALLOC"
  NAT_ID=$(aws ec2 create-nat-gateway --subnet-id "$PUB_A" --allocation-id "$EIP_ALLOC" \
           --query NatGateway.NatGatewayId --output text)
  aws ec2 wait nat-gateway-available --nat-gateway-ids "$NAT_ID"
  tag "$NAT_ID" aws30-nat
  aws ec2 create-route --route-table-id "$PRI_RT" --destination-cidr-block 0.0.0.0/0 --nat-gateway-id "$NAT_ID" >/dev/null
  save NAT_ID "$NAT_ID"
fi

echo "Done. IDs saved to $OUT. Tags: $TAGS"
