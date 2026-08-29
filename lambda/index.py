import base64
import json
import os
import uuid
from datetime import datetime, timezone
from zoneinfo import ZoneInfo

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
    if method == "GET":
        date = (event.get("queryStringParameters") or {}).get("date")
        if not date:
            return response(400, {"error": "date is required"})
        result = table.query(IndexName="date-time-index", KeyConditionExpression="#d = :d", ExpressionAttributeNames={"#d": "date", "#t": "time"}, ExpressionAttributeValues={":d": date}, ProjectionExpression="#t")
        return response(200, {"date": date, "booked": [item["time"] for item in result.get("Items", [])]})
    try:
        raw = event.get("body") or "{}"
        if event.get("isBase64Encoded"):
            raw = base64.b64decode(raw).decode()
        data = json.loads(raw)
        if any(not data.get(key) for key in ("service", "customerName", "customerPhone", "date", "time")): 
            return response(400, {"error": "service, date and time are required"})
        requested = datetime.strptime(f"{data['date']} {data['time']}", "%Y-%m-%d %H:%M").replace(tzinfo=ZoneInfo("America/Sao_Paulo"))
        if requested <= datetime.now(ZoneInfo("America/Sao_Paulo")):
            return response(400, {"error": "selected time is in the past"})
        item = {
            "bookingId": str(uuid.uuid4()),
            "createdAt": datetime.now(timezone.utc).isoformat(),
            "service": str(data["service"]),
            "customerName": str(data.get("customerName", "")),
            "customerPhone": str(data.get("customerPhone", "")),
            "date": str(data["date"]),
            "time": str(data["time"]),
            "price": str(data.get("price", "")),
            "duration": int(data.get("duration", 1)),
            "total": int(data.get("total", 0)),
            "complementos": data.get("complementos", []),
        }
        table.put_item(Item=item)
        complements = ", ".join(x.get("name", "") for x in item["complementos"])
        message = (f"Novo agendamento\\n\\nCliente: {item['customerName']}\\nWhatsApp: {item['customerPhone']}\\n\\n"
                   f"Serviço: {item['service']}\\nData: {item['date']}\\n"
                   f"Horário: {item['time']}\\nComplementos: {complements}\\nTotal: R$ {item['total']}")
        sns.publish(TopicArn=os.environ["TOPIC_ARN"], Subject="Novo agendamento - Alison Estevam", Message=message)
        return response(201, {"bookingId": item["bookingId"], "message": "Booking saved"})
    except (ValueError, TypeError, json.JSONDecodeError):
        return response(400, {"error": "invalid payload"})
    except Exception:
        return response(500, {"error": "internal error"})
