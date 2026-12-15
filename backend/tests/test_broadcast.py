
import json
import time
from unittest.mock import Mock


def make_stream_event(event_name="MODIFY"):

    return {
        "Records": [
            {
                "eventName": event_name,
                "dynamodb": {
                    "NewImage": {
                        "id": {"S": "resume"},
                        "count": {"N": "10"}
                    }
                }
            }
        ]
    }


def test_broadcast_statistics(load_lambda, tables, monkeypatch):

    broadcast = load_lambda("broadcast")

    tables["visitors"].put_item(
        Item={
            "id": "resume",
            "count": 10
        }
    )

    for connection_id in ["connection-1", "connection-2"]:

        tables["connections"].put_item(
            Item={
                "connectionId": connection_id,
                "ready": True,
                "expiresAt": int(time.time()) + 7200
            }
        )

    post_message = Mock()

    monkeypatch.setattr(
        broadcast.client,
        "post_to_connection",
        post_message
    )

    response = broadcast.lambda_handler(
        make_stream_event(),
        None
    )

    assert response["count"] == 10
    assert response["activeConnections"] == 2
    assert response["messagesSent"] == 2

    assert post_message.call_count == 2

    for call in post_message.call_args_list:

        message = json.loads(call.kwargs["Data"])

        assert message["type"] == "visitorCount"
        assert message["count"] == 10
        assert message["activeConnections"] == 2
        assert isinstance(message["timestamp"], int)


def test_connection_filtering(load_lambda, tables):

    broadcast = load_lambda("broadcast")

    now = int(time.time())

    connections = [
        {
            "connectionId": "active",
            "ready": True,
            "expiresAt": now + 7200
        },
        {
            "connectionId": "expired",
            "ready": True,
            "expiresAt": now - 100
        },
        {
            "connectionId": "not-ready",
            "ready": False,
            "expiresAt": now + 7200
        }
    ]

    for connection in connections:

        tables["connections"].put_item(
            Item=connection
        )

    result = broadcast.get_active_connections()

    assert len(result) == 1
    assert result[0]["connectionId"] == "active"


def test_stale_connection_removal(
    load_lambda,
    tables,
    monkeypatch
):

    broadcast = load_lambda("broadcast")

    tables["connections"].put_item(
        Item={
            "connectionId": "stale-connection",
            "ready": True,
            "expiresAt": int(time.time()) + 7200
        }
    )

    gone_error = broadcast.client.exceptions.GoneException(
        {
            "Error": {
                "Code": "GoneException",
                "Message": "Connection no longer exists"
            }
        },
        "PostToConnection"
    )

    post_message = Mock(side_effect=gone_error)

    monkeypatch.setattr(
        broadcast.client,
        "post_to_connection",
        post_message
    )

    response = broadcast.lambda_handler(
        make_stream_event(),
        None
    )

    assert response["messagesSent"] == 0

    result = tables["connections"].get_item(
        Key={
            "connectionId": "stale-connection"
        }
    )

    assert "Item" not in result


def test_empty_stream_event(load_lambda, tables):

    broadcast = load_lambda("broadcast")

    response = broadcast.lambda_handler(
        {"Records": []},
        None
    )

    assert response["messagesSent"] == 0


def test_disconnection_broadcast(
    load_lambda,
    tables,
    monkeypatch
):

    broadcast = load_lambda("broadcast")

    tables["connections"].put_item(
        Item={
            "connectionId": "remaining-connection",
            "ready": True,
            "expiresAt": int(time.time()) + 7200
        }
    )

    post_message = Mock()

    monkeypatch.setattr(
        broadcast.client,
        "post_to_connection",
        post_message
    )

    event = {
        "Records": [
            {
                "eventName": "REMOVE",
                "dynamodb": {
                    "Keys": {
                        "connectionId": {
                            "S": "closed-connection"
                        }
                    }
                }
            }
        ]
    }

    response = broadcast.lambda_handler(event, None)

    assert response["activeConnections"] == 1
    assert response["messagesSent"] == 1
