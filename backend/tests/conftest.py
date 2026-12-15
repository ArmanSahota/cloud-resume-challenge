
import importlib.util
from pathlib import Path

import boto3
import pytest
from moto import mock_aws


FUNCTIONS_DIR = Path(__file__).resolve().parents[1] / "functions"


@pytest.fixture
def aws_environment(monkeypatch):

    monkeypatch.setenv("AWS_ACCESS_KEY_ID", "testing")
    monkeypatch.setenv("AWS_SECRET_ACCESS_KEY", "testing")
    monkeypatch.setenv("AWS_SESSION_TOKEN", "testing")
    monkeypatch.setenv("AWS_DEFAULT_REGION", "us-west-2")
    monkeypatch.setenv("AWS_EC2_METADATA_DISABLED", "true")

    monkeypatch.setenv(
        "CONNECTIONS_TABLE",
        "cloud-resume-connections"
    )

    monkeypatch.setenv(
        "VISITORS_TABLE",
        "cloud-resume-visitors"
    )

    monkeypatch.setenv("COUNTER_ID", "resume")
    monkeypatch.setenv("CONNECTION_TTL", "7200")

    monkeypatch.setenv(
        "WEBSOCKET_ENDPOINT",
        "https://example.invalid/prod"
    )

    with mock_aws():
        yield


@pytest.fixture
def tables(aws_environment):

    dynamodb = boto3.resource("dynamodb")

    connections = dynamodb.create_table(
        TableName="cloud-resume-connections",
        KeySchema=[
            {
                "AttributeName": "connectionId",
                "KeyType": "HASH"
            }
        ],
        AttributeDefinitions=[
            {
                "AttributeName": "connectionId",
                "AttributeType": "S"
            }
        ],
        BillingMode="PAY_PER_REQUEST"
    )

    visitors = dynamodb.create_table(
        TableName="cloud-resume-visitors",
        KeySchema=[
            {
                "AttributeName": "id",
                "KeyType": "HASH"
            }
        ],
        AttributeDefinitions=[
            {
                "AttributeName": "id",
                "AttributeType": "S"
            }
        ],
        BillingMode="PAY_PER_REQUEST"
    )

    visitors.put_item(
        Item={
            "id": "resume",
            "count": 0
        }
    )

    return {
        "connections": connections,
        "visitors": visitors
    }


@pytest.fixture
def load_lambda(tables):

    def load(function_name):

        path = (
            FUNCTIONS_DIR
            / function_name
            / "lambda_function.py"
        )

        spec = importlib.util.spec_from_file_location(
            f"{function_name}_lambda",
            path
        )

        module = importlib.util.module_from_spec(spec)

        spec.loader.exec_module(module)

        return module

    return load
