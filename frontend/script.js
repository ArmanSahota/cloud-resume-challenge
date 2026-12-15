
const WEBSOCKET_URL =
    "wss://fzjomrzhgk.execute-api.us-west-2.amazonaws.com/prod/";

const counter = document.getElementById("visitor-count");
const status = document.getElementById("connection-status");
const dot = document.querySelector(".connection .dot");

let socket;
let pageViewSent = false;
let latestCount = -1;
let reconnectDelay = 1000;

function updateStatus(message, color) {
    status.textContent = message;

    if (dot) {
        dot.style.backgroundColor = color;
    }
}

function connect() {
    updateStatus("Connecting...", "#eab308");

    socket = new WebSocket(WEBSOCKET_URL);

    socket.onopen = () => {
        updateStatus("Live connection", "#22c55e");
        reconnectDelay = 1000;

        if (!pageViewSent) {
            socket.send(JSON.stringify({
                action: "visit"
            }));

            pageViewSent = true;
        } else {
            socket.send(JSON.stringify({
                action: "getCount"
            }));
        }
    };

    socket.onmessage = (event) => {
        try {
            const data = JSON.parse(event.data);

            if (
                data.type === "visitorCount" &&
                Number.isSafeInteger(data.count) &&
                data.count >= 0 &&
                data.count >= latestCount
            ) {
                latestCount = data.count;
                counter.textContent =
                    data.count.toLocaleString();
            }
        } catch (error) {
            console.error("Invalid WebSocket message:", error);
        }
    };

    socket.onerror = (error) => {
        console.error("WebSocket error:", error);
        updateStatus("Connection error", "#ef4444");
    };

    socket.onclose = () => {
        updateStatus("Reconnecting...", "#eab308");

        const delay = reconnectDelay + Math.random() * 500;

        setTimeout(connect, delay);

        reconnectDelay = Math.min(
            reconnectDelay * 2,
            30000
        );
    };
}

connect();
