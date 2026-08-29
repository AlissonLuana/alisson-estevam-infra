import base64
import json
import os
import uuid
from datetime import datetime, timezone

import boto3

table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])
sns = boto3.client("sns")
HEADERS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "content-type",
    "Access-Control-Allow-Methods": "POST,OPTIONS",
}


def response(status, body):
    return {"statusCode": status, "headers": HEADERS, "body": json.dumps(body, ensure_ascii=False)}


def handler(event, context):
    method = event.get("requestContext", {}).get("http", {}).get("method")
    if method == "OPTIONS":
        return response(204, {})
    try:
        raw = event.get("body") or "{}"
        if event.get("isBase64Encoded"):
            raw = base64.b64decode(raw).decode()
        data = json.loads(raw)
        if any(not data.get(key) for key in ("service", "date", "time")):
            return response(400, {"error": "service, date and time are required"})
        item = {
            "bookingId": str(uuid.uuid4()),
            "createdAt": datetime.now(timezone.utc).isoformat(),
            "service": str(data["service"]),
            "date": str(data["date"]),
            "time": str(data["time"]),
            "price": str(data.get("price", "")),
            "duration": int(data.get("duration", 1)),
            "total": int(data.get("total", 0)),
            "complementos": data.get("complementos", []),
        }
        table.put_item(Item=item)
        complements = ", ".join(x.get("name", "") for x in item["complementos"])
        message = (f"Novo agendamento\\n\\nServiço: {item['service']}\\nData: {item['date']}\\n"
                   f"Horário: {item['time']}\\nComplementos: {complements}\\nTotal: R$ {item['total']}")
        sns.publish(TopicArn=os.environ["TOPIC_ARN"], Subject="Novo agendamento - Alison Estevam", Message=message)
        return response(201, {"bookingId": item["bookingId"], "message": "Booking saved"})
    except (ValueError, TypeError, json.JSONDecodeError):
        return response(400, {"error": "invalid payload"})
    except Exception:
        return response(500, {"error": "internal error"})
