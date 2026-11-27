#!/usr/bin/env bash
# Creates roles, one tagged EC2 instance with the CodeDeploy agent, the application and a deployment group.
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
TRUST_EC2='{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
TRUST_CD='{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"codedeploy.amazonaws.com"},"Action":"sts:AssumeRole"}]}'

# Instance role: Session Manager plus read access to the artifact bucket.
aws iam create-role --role-name aws30-deploy-ec2 --assume-role-policy-document "$TRUST_EC2" >/dev/null
aws iam attach-role-policy --role-name aws30-deploy-ec2 --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam put-role-policy --role-name aws30-deploy-ec2 --policy-name artifacts --policy-document \
  "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"s3:GetObject\",\"Resource\":[\"arn:aws:s3:::aws30-artifacts-${ACCOUNT_ID}/*\",\"arn:aws:s3:::aws-codedeploy-${REGION}/*\"]}]}"
aws iam create-instance-profile --instance-profile-name aws30-deploy-ec2 >/dev/null
aws iam add-role-to-instance-profile --instance-profile-name aws30-deploy-ec2 --role-name aws30-deploy-ec2

# Service role for CodeDeploy itself.
aws iam create-role --role-name aws30-codedeploy --assume-role-policy-document "$TRUST_CD" >/dev/null
aws iam attach-role-policy --role-name aws30-codedeploy --policy-arn arn:aws:iam::aws:policy/service-role/AWSCodeDeployRole

echo "Waiting for IAM to propagate..."
sleep 15

AMI="$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query Parameter.Value --output text)"
USER_DATA=$(cat <<SCRIPT
#!/bin/bash
dnf install -y ruby wget
cd /tmp && wget -q https://aws-codedeploy-${REGION}.s3.${REGION}.amazonaws.com/latest/install
chmod +x install && ./install auto
SCRIPT
)

aws ec2 run-instances \
  --image-id "$AMI" --instance-type t3.micro \
  --iam-instance-profile Name=aws30-deploy-ec2 \
  --metadata-options HttpTokens=required \
  --user-data "$USER_DATA" \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=aws30-deploy},{Key=project,Value=aws-30-days}]' \
  --query 'Instances[0].InstanceId' --output text

aws deploy create-application --application-name aws30-app --compute-platform Server >/dev/null
aws deploy create-deployment-group \
  --application-name aws30-app \
  --deployment-group-name aws30-dg \
  --service-role-arn "arn:aws:iam::${ACCOUNT_ID}:role/aws30-codedeploy" \
  --ec2-tag-filters Key=Name,Value=aws30-deploy,Type=KEY_AND_VALUE \
  --deployment-config-name CodeDeployDefault.AllAtOnce \
  --auto-rollback-configuration enabled=true,events=DEPLOYMENT_FAILURE >/dev/null
echo "Application aws30-app and deployment group aws30-dg created."
