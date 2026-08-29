# Infraestrutura AWS — Alisson Estevam LP

Terraform da infraestrutura de recebimento de agendamentos:

`Landing Page → API Gateway HTTP → Lambda Python → DynamoDB`

## Recursos

- API Gateway HTTP com `POST /bookings` e CORS;
- Lambda Python 3.12;
- DynamoDB `PAY_PER_REQUEST` (on-demand);
- IAM role com menor privilégio para a Lambda;
- CloudWatch Logs padrão da Lambda.

## Uso

```bash
terraform init
terraform plan
terraform apply
terraform output booking_endpoint
```

Configure credenciais AWS fora do repositório, preferencialmente via perfil local ou OIDC. Nunca salve access keys em arquivos `.tf`, `.tfvars` ou no Git.

> A infraestrutura já foi criada anteriormente por CloudFormation para o ambiente atual. Antes de executar `terraform apply` neste repositório, importe os recursos existentes para o state (`terraform import`) ou use outro ambiente; caso contrário, o Terraform tentará criar recursos duplicados.
