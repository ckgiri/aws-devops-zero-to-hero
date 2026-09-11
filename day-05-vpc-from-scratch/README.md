# Day 5: Build a VPC From Scratch

## Overview

A VPC (Virtual Private Cloud) is your own private network inside AWS. You decide its address range, how it is split into subnets and which parts can reach the internet. Today you build one from nothing with public and private subnets across two Availability Zones. By the end you understand where every packet goes and why.

## How it works

### Your own private network

A **VPC** (Virtual Private Cloud) is a private network that belongs to you inside AWS. Nothing can reach the resources in it unless you allow it.

A simple way to picture it is an office building:

| Network part | In the building |
| --- | --- |
| VPC with an address range such as `10.20.0.0/16` | The building, with 65,536 room numbers |
| Subnet such as `10.20.1.0/24` | One floor, with 256 room numbers |
| Internet gateway | The main entrance from the street |
| Route table | The signs in the corridors that tell traffic where to go |

Each subnet sits in one Availability Zone. Your VPC can have subnets in several zones.

### Public and private subnets

A subnet is **public** when its route table sends internet traffic (`0.0.0.0/0`) to the internet gateway. Things that must be reachable from the internet, such as load balancers, go here.

A subnet is **private** when it has no route to the internet gateway. Application servers and databases go here, so nobody on the internet can connect to them directly.

### How private servers reach the internet

Private servers still need to download updates. A **NAT gateway** sits in a public subnet and lets private servers start connections to the internet, while blocking any connection coming in. It works like a mailroom: your letters go out, but visitors cannot walk up to your floor.

NAT gateways cost money every hour, so the NAT step in this lab is optional.

### Why two Availability Zones

Each zone is a separate data center. With one public and one private subnet in each of two zones, your app keeps running even if a whole zone goes down.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | Free (VPC, subnets, route tables and internet gateways cost nothing). The optional NAT gateway step is billed hourly. | Day 1 |

## What you will build

A production-shaped network: one VPC across two availability zones, with public subnets for load balancers and private subnets for applications. One script builds it, one script removes it.

```mermaid
flowchart TB
    I((Internet)) <--> IGW[Internet gateway]
    subgraph VPC["aws30-vpc 10.20.0.0/16"]
        subgraph A["ap-south-1a"]
            PA["public-a 10.20.0.0/24"]
            PRA["private-a 10.20.10.0/24"]
        end
        subgraph B["ap-south-1b"]
            PB["public-b 10.20.1.0/24"]
            PRB["private-b 10.20.11.0/24"]
        end
    end
    IGW <--> PA
    IGW <--> PB
    PRA -.->|optional NAT| PA
    PRB -.->|optional NAT| PA
```

## Why it matters

Every serious AWS workload runs in a VPC you designed. The default VPC puts every subnet on the internet, which is fine for a quick test and wrong for databases and internal services. Building one by hand once makes Terraform modules (Day 12) and EKS networking (Day 27) understandable instead of magic.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| VPC | Your private network in one region, with a CIDR range such as `10.20.0.0/16` |
| Subnet | A slice of the VPC range in one availability zone |
| Route table | Rules for where traffic leaving a subnet goes |
| Internet gateway | The VPC's door to the internet, for subnets that route to it |
| Public subnet | Its route table sends `0.0.0.0/0` to the internet gateway |
| Private subnet | No route to the internet gateway |
| NAT gateway | Lets private subnets open outbound connections; billed per hour and per GB |
| VPC endpoint | Private access to AWS services without the internet |

## Plan the addresses first

| Subnet | Zone | CIDR | Usable IPs | Holds |
| --- | --- | --- | --- | --- |
| public-a | a | `10.20.0.0/24` | 251 | Load balancers, NAT |
| public-b | b | `10.20.1.0/24` | 251 | Load balancers |
| private-a | a | `10.20.10.0/24` | 251 | App servers, databases |
| private-b | b | `10.20.11.0/24` | 251 | App servers, databases |

AWS reserves 5 addresses in every subnet, so a `/24` has 251 usable, not 256.

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
cd day-05-vpc-from-scratch
bash create-vpc.sh
```

[create-vpc.sh](create-vpc.sh) creates, in order:

1. The VPC with DNS hostnames enabled.
2. Four subnets across two zones.
3. An internet gateway attached to the VPC.
4. A public route table with `0.0.0.0/0 → igw`, associated with both public subnets.
5. A private route table with only the local route, associated with both private subnets.
6. A free S3 gateway endpoint on the private route table, so private instances can reach S3 without internet.
7. Public IPv4 auto-assign **off** on all subnets. Instances get public IPs only when you ask.

It saves every ID to `vpc-ids.env`, which the cleanup script reads.

Optional, billed hourly: `WITH_NAT=yes bash create-vpc.sh` adds one NAT gateway in public-a and a default route to it from the private route table. Production uses one NAT per zone; one is enough to learn.

## Verify

```bash
source vpc-ids.env
aws ec2 describe-route-tables --filters Name=vpc-id,Values=$VPC_ID \
  --query "RouteTables[].{Table:Tags[?Key=='Name']|[0].Value,Routes:Routes[].[DestinationCidrBlock,GatewayId]}" \
  --output json
```

You should see:

- `aws30-public-rt`: `10.20.0.0/16 → local` and `0.0.0.0/0 → igw-...`
- `aws30-private-rt`: `10.20.0.0/16 → local` and an S3 prefix list route to `vpce-...`

Then prove the difference: launch the Day 3 instance once in public-a with `--associate-public-ip-address` (it serves the page) and once in private-a (it cannot be reached from the internet, and without NAT it cannot install Nginx either, so user data fails).

## Cleanup

```bash
bash cleanup.sh
```

[cleanup.sh](cleanup.sh) deletes in reverse dependency order: NAT gateway and its Elastic IP, endpoint, route table associations, route tables, internet gateway, subnets, VPC. Terminate any instances in the VPC first.

## Troubleshooting

| Problem | Cause |
| --- | --- |
| `DependencyViolation` when deleting | Something still uses it: an instance, ENI, NAT or endpoint. Check `aws ec2 describe-network-interfaces --filters Name=vpc-id,Values=$VPC_ID`. |
| Instance in public subnet unreachable | No public IP, security group closed, or wrong route table association |
| Private instance cannot `apt update` | Expected without NAT. Add NAT, or use VPC endpoints and a pre-built AMI. |
| `InvalidSubnet.Conflict` | CIDRs overlap. Check the plan table. |

## Production notes

- Use three zones for production if the region has them.
- One NAT gateway per zone avoids a cross-zone single point of failure.
- Add interface endpoints for SSM, ECR, CloudWatch Logs and STS so private instances work without NAT.
- Turn on VPC Flow Logs (Day 6).
- Plan CIDRs across all accounts and on-premises networks before you build. Overlaps block peering and Transit Gateway later.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [How Amazon VPC works](https://docs.aws.amazon.com/vpc/latest/userguide/how-it-works.html)
- [Subnet CIDR blocks](https://docs.aws.amazon.com/vpc/latest/userguide/subnet-sizing.html)
- [NAT gateways](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway.html)
- [Gateway endpoints](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html)

Previous: [Day 4](../day-04-ebs-amis-and-patching/README.md) · Next: [Day 6: VPC security](../day-06-vpc-security/README.md)
