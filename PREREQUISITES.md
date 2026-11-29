# Before Day 1

You need four things. Setting them up takes about an hour.

## 1. A computer with a terminal

| System | Use |
| --- | --- |
| Windows 10/11 | WSL with Ubuntu: `wsl --install -d Ubuntu` in an admin PowerShell |
| macOS | The built-in Terminal app |
| Linux | Any shell |
| Nothing installed | AWS CloudShell in the AWS console (free, has the AWS CLI already) |

Labs were written for Ubuntu 22.04 or 24.04 with bash. They also work on macOS with small differences, noted where they matter.

## 2. Basic Linux comfort

You should be able to move between directories, edit a file, and run a script. If not, spend a day on a Linux basics course first. The free [Cloud Mastery Days 1 to 15](https://github.com/ckgiri/cloud-mastery) cover everything needed.

## 3. Tools

| Tool | Needed from | Install guide |
| --- | --- | --- |
| AWS CLI v2 | Day 1 | [docs.aws.amazon.com/cli](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) |
| Git | Day 13 | [git-scm.com](https://git-scm.com/downloads) |
| Python 3.10+ | Day 10 | Preinstalled on Ubuntu |
| Terraform 1.10+ | Day 12 | [developer.hashicorp.com/terraform/install](https://developer.hashicorp.com/terraform/install) |
| AWS SAM CLI | Day 23 | [SAM CLI install](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-sam-cli.html) |
| Docker | Day 25 | [docs.docker.com/engine/install](https://docs.docker.com/engine/install/) |
| kubectl and eksctl | Day 27 | [EKS user guide: setting up](https://docs.aws.amazon.com/eks/latest/userguide/setting-up.html) |
| Session Manager plugin | Day 26 | [Install the plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) |
| OpenSSL and jq | Days 21, 28 | `sudo apt install openssl jq` |

## 4. An AWS account

Day 1 walks through creating one safely. Do not create access keys. Day 1 sets up short-lived credentials instead.

## Check your setup

```bash
aws --version
git --version
python3 --version
terraform -version
docker --version
```
