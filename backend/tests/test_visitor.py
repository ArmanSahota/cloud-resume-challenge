
import json


def make_event(connection_id, route):

    return {
        "requestContext": {
            "connectionId": connection_id,
            "routeKey": route
        }
    }


def test_first_visit(load_lambda, tables):

    connect = load_lambda("connect")
    visitor = load_lambda("visitor")

    event = make_event("connection-1", "visit")

    connect.lambda_handler(event, None)

    response = visitor.lambda_handler(event, None)

    body = json.loads(response["body"])

    assert response["statusCode"] == 200
    assert body["count"] == 1

    item = tables["connections"].get_item(
        Key={"connectionId": "connection-1"}
    )["Item"]

    assert item["ready"] is True
    assert item["counted"] is True


def test_duplicate_visit(load_lambda, tables):

    connect = load_lambda("connect")
    visitor = load_lambda("visitor")

    event = make_event("connection-1", "visit")

    connect.lambda_handler(event, None)

    for _ in range(5):

        response = visitor.lambda_handler(event, None)

        body = json.loads(response["body"])

        assert body["count"] == 1

    item = tables["visitors"].get_item(
        Key={"id": "resume"}
    )["Item"]

    assert item["count"] == 1


def test_multiple_connections(load_lambda, tables):

    connect = load_lambda("connect")
    visitor = load_lambda("visitor")

    for connection_id in ["connection-1", "connection-2"]:

        event = make_event(connection_id, "visit")

        connect.lambda_handler(event, None)
        visitor.lambda_handler(event, None)

    item = tables["visitors"].get_item(
        Key={"id": "resume"}
    )["Item"]

    assert item["count"] == 2


def test_get_count(load_lambda, tables):

    connect = load_lambda("connect")
    visitor = load_lambda("visitor")

    event = make_event("connection-1", "getCount")

    connect.lambda_handler(event, None)

    response = visitor.lambda_handler(event, None)

    body = json.loads(response["body"])

    assert response["statusCode"] == 200
    assert body["count"] == 0

    item = tables["connections"].get_item(
        Key={"connectionId": "connection-1"}
    )["Item"]

    assert item["ready"] is True


def test_invalid_route(load_lambda, tables):

    visitor = load_lambda("visitor")

    event = make_event("connection-1", "invalid")

    response = visitor.lambda_handler(event, None)

    assert response["statusCode"] == 400


def test_missing_connection_visit(load_lambda, tables):

    visitor = load_lambda("visitor")

    event = make_event("nonexistent-connection", "visit")

    response = visitor.lambda_handler(event, None)

    body = json.loads(response["body"])

    assert body["count"] == 0

    result = tables["connections"].get_item(
        Key={"connectionId": "nonexistent-connection"}
    )

    assert "Item" not in result
