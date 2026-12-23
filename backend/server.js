import http from "node:http";
import fs from "node:fs/promises";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const DATA_FILE = path.join(__dirname, "data.json");

const PORT = Number(process.env.PORT) || 3000;
const PAYMENT_MODE = process.env.PAYMENT_MODE || "anajakpay";
const MERCHANT_NAME = process.env.MERCHANT_NAME || "ANAJAK STYLE";
const MERCHANT_CITY = process.env.MERCHANT_CITY || "Phnom Penh";
const MERCHANT_ID = process.env.MERCHANT_ID || "anajakstyle@aba";
const ANAJAKPAY_PROFILE_ID = process.env.ANAJAKPAY_PROFILE_ID;
const ANAJAKPAY_SECRET = process.env.ANAJAKPAY_SECRET;
const ANAJAKPAY_BASE_URL = process.env.ANAJAKPAY_BASE_URL;
const SUCCESS_URL =
  process.env.SUCCESS_URL || "http://localhost:3000/payments/webhook";

export function crc16(str) {
  let crc = 0xffff;
  for (let i = 0; i < str.length; i++) {
    crc ^= str.charCodeAt(i) << 8;
    for (let j = 0; j < 8; j++) {
      if ((crc & 0x8000) !== 0) {
        crc = ((crc << 1) ^ 0x1021) & 0xffff;
      } else {
        crc = (crc << 1) & 0xffff;
      }
    }
  }
  return crc.toString(16).toUpperCase().padStart(4, "0");
}

export function tlv(tag, value) {
  const v = String(value ?? "");
  const l = String(v.length).padStart(2, "0");
  return `${tag}${l}${v}`;
}

export function generateBakongKhqr({
  merchantId = MERCHANT_ID,
  merchantName = MERCHANT_NAME,
  merchantCity = MERCHANT_CITY,
  amount,
  currency = "840",
  transactionId,
}) {
  const isDynamic =
    amount !== undefined && amount !== null && Number(amount) > 0;
  let payload = "";

  payload += tlv("00", "01");
  payload += tlv("01", isDynamic ? "12" : "11");

  const merchantInfoSub =
    tlv("00", merchantId) + tlv("01", "123456") + tlv("02", "ABA Bank");
  payload += tlv("30", merchantInfoSub);

  payload += tlv("52", "5999");
  payload += tlv("53", currency);

  if (isDynamic) {
    const amtStr = Number(amount).toFixed(2);
    payload += tlv("54", amtStr);
  }

  payload += tlv("58", "KH");
  payload += tlv("59", merchantName);
  payload += tlv("60", merchantCity);

  if (transactionId) {
    const addSub = tlv("01", transactionId);
    payload += tlv("62", addSub);
  }

  if (isDynamic) {
    const nowMs = Date.now();
    const expireMs = nowMs + 5 * 60 * 1000;
    const timeSub = tlv("00", nowMs) + tlv("01", expireMs);
    payload += tlv("99", timeSub);
  }

  payload += "6304";
  const checksum = crc16(payload);
  return payload + checksum;
}

export async function readData() {
  try {
    const raw = await fs.readFile(DATA_FILE, "utf8");
    return JSON.parse(raw);
  } catch {
    return { products: [], users: [], orders: [] };
  }
}

export async function writeData(data) {
  await fs.writeFile(DATA_FILE, JSON.stringify(data, null, 2), "utf8");
}

function parseBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let totalLength = 0;
    req.on("data", (chunk) => {
      chunks.push(chunk);
      totalLength += chunk.length;
      if (totalLength > 10 * 1024 * 1024) {
        reject(new Error("Payload too large"));
      }
    });
    req.on("end", () => {
      if (chunks.length === 0) return resolve({});
      const body = Buffer.concat(chunks).toString("utf8");
      if (!body.trim()) return resolve({});
      try {
        resolve(JSON.parse(body));
      } catch {
        try {
          const params = new URLSearchParams(body);
          resolve(Object.fromEntries(params.entries()));
        } catch {
          resolve({});
        }
      }
    });
    req.on("error", reject);
  });
}

function sendJson(res, statusCode, data) {
  res.writeHead(statusCode, {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
    "Access-Control-Allow-Headers":
      "Content-Type, Authorization, X-Requested-With",
  });
  res.end(JSON.stringify(data));
}

export async function handleRequest(req, res) {
  if (req.method === "OPTIONS") {
    res.writeHead(204, {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
      "Access-Control-Allow-Headers":
        "Content-Type, Authorization, X-Requested-With",
    });
    return res.end();
  }

  const parsedUrl = new URL(
    req.url,
    `http://${req.headers.host || "localhost"}`,
  );
  const pathname = parsedUrl.pathname;

  try {
    if (req.method === "GET" && pathname.startsWith("/images/")) {
      const safeFile = path.basename(pathname);
      const imgPath = path.join(__dirname, "public", "images", safeFile);
      try {
        const imgBuf = await fs.readFile(imgPath);
        const isPng = imgBuf[0] === 0x89 && imgBuf[1] === 0x50;
        res.writeHead(200, {
          "Content-Type": isPng ? "image/png" : "image/jpeg",
          "Access-Control-Allow-Origin": "*",
          "Cache-Control": "public, max-age=86400",
        });
        return res.end(imgBuf);
      } catch {
        return sendJson(res, 404, { error: "Image not found" });
      }
    }
    if (req.method === "GET" && pathname === "/products") {
      const data = await readData();
      let list = data.products || [];

      const category = parsedUrl.searchParams.get("category");
      if (category) {
        list = list.filter(
          (p) => (p.category || "").toLowerCase() === category.toLowerCase(),
        );
      }

      const q = parsedUrl.searchParams.get("q");
      if (q) {
        const query = q.toLowerCase();
        list = list.filter(
          (p) =>
            (p.title || "").toLowerCase().includes(query) ||
            (p.description || "").toLowerCase().includes(query),
        );
      }

      return sendJson(res, 200, list);
    }

    if (req.method === "POST" && pathname === "/auth/login") {
      const body = await parseBody(req);
      const { username, password } = body;

      if (!username || !password) {
        return sendJson(res, 400, {
          error: "Username and password are required",
        });
      }

      const data = await readData();
      const registeredUser = (data.users || []).find(
        (u) => u.username.toLowerCase() === username.toLowerCase(),
      );

      if (registeredUser) {
        if (registeredUser.password !== password) {
          return sendJson(res, 401, { error: "Invalid username or password" });
        }
        const token = "jwt_" + crypto.randomBytes(16).toString("hex");
        return sendJson(res, 200, { token, user: registeredUser });
      }

      if (username.trim() !== "") {
        const token = "jwt_" + crypto.randomBytes(16).toString("hex");
        return sendJson(res, 200, {
          token,
          user: {
            username,
            name: username,
            phone: "012 345 678",
            address: "Phnom Penh, Cambodia",
          },
        });
      }

      return sendJson(res, 401, { error: "Invalid username or password" });
    }

    if (req.method === "POST" && pathname === "/auth/register") {
      const body = await parseBody(req);
      const { username, password, name, phone, address } = body;

      if (
        !username ||
        !password ||
        String(username).trim() === "" ||
        String(password).trim() === ""
      ) {
        return sendJson(res, 400, {
          error: "Username and password are required",
        });
      }

      const data = await readData();
      const users = data.users || [];
      const cleanUsername = String(username).trim();
      const exists = users.some(
        (u) => (u.username || "").toLowerCase() === cleanUsername.toLowerCase(),
      );
      if (exists) {
        return sendJson(res, 409, { error: "Username is already taken" });
      }

      const newUser = {
        username: cleanUsername,
        password: String(password),
        name: String(name || cleanUsername).trim(),
        phone: String(phone || "012 345 678").trim(),
        address: String(address || "Phnom Penh, Cambodia").trim(),
      };

      data.users = [newUser, ...users];
      await writeData(data);

      const token = "jwt_" + crypto.randomBytes(16).toString("hex");
      return sendJson(res, 201, { token, user: newUser });
    }

    if (req.method === "GET" && pathname === "/auth/profile") {
      const data = await readData();
      const requestedUsername = parsedUrl.searchParams.get("username");
      const matchedUser = requestedUsername
        ? (data.users || []).find(
            (u) =>
              (u.username || "").toLowerCase() ===
              requestedUsername.toLowerCase(),
          )
        : null;
      const user = matchedUser ||
        data.users?.[0] || {
          username: "minea",
          name: "Dy Minea",
          phone: "012 345 678",
          address: "St. 2004, Sen Sok, Phnom Penh",
        };
      return sendJson(res, 200, user);
    }

    if (req.method === "GET" && pathname === "/orders") {
      const data = await readData();
      const orders = (data.orders || []).slice().reverse();
      return sendJson(res, 200, orders);
    }

    if (req.method === "POST" && pathname === "/orders") {
      const body = await parseBody(req);
      const items = body.items || [];
      const amount = Number(body.amount || 0);
      const address = body.address || "St. 2004, Sen Sok, Phnom Penh";
      const phone = body.phone || "012 345 678";
      const txId = "QR_" + Math.floor(Date.now() / 1000);

      const cleanAmount = Number(amount.toFixed(2));
      const amountStr =
        cleanAmount % 1 === 0
          ? String(Math.floor(cleanAmount))
          : String(cleanAmount);
      const remark = body.remark || `Order ${txId}`;

      const hashInput = `${ANAJAKPAY_SECRET}${txId}${amountStr}${SUCCESS_URL}${remark}`;
      const hash = crypto.createHash("sha1").update(hashInput).digest("hex");

      const checkoutUrl = `${ANAJAKPAY_BASE_URL}/payment/requestv2/${ANAJAKPAY_PROFILE_ID}?transaction_id=${encodeURIComponent(
        txId,
      )}&amount=${encodeURIComponent(amountStr)}&hash=${encodeURIComponent(
        hash,
      )}&success_url=${encodeURIComponent(SUCCESS_URL)}`;

      let qr = "";
      let qrUrl = null;
      let md5 = "";

      if (PAYMENT_MODE === "anajakpay") {
        try {
          const directApiUrl = `${ANAJAKPAY_BASE_URL}/${ANAJAKPAY_PROFILE_ID}/payment-gateway/v1/payments/qr-api-khqrcc`;
          const formParams = new URLSearchParams({
            transaction_id: txId,
            amount: amountStr,
            success_url: SUCCESS_URL,
            remark,
            hash,
          });

          const resp = await fetch(directApiUrl, {
            method: "POST",
            headers: { "Content-Type": "application/x-www-form-urlencoded" },
            body: formParams,
            signal: AbortSignal.timeout(5000),
          });

          if (resp.ok) {
            const result = await resp.json();
            if (result.responseCode === 0 && result.data?.qr) {
              qr = result.data.qr;
              qrUrl = result.data.qr_url || null;
              md5 =
                result.data.md5 ||
                crypto.createHash("md5").update(qr).digest("hex");
            }
          }
        } catch {}
      }

      if (!qr) {
        qr = generateBakongKhqr({
          merchantId: MERCHANT_ID,
          merchantName: MERCHANT_NAME,
          merchantCity: MERCHANT_CITY,
          amount,
          currency: "840",
          transactionId: txId,
        });
        md5 = crypto.createHash("md5").update(qr).digest("hex");
      }

      const now = new Date();
      const dateFormatted = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}-${String(now.getDate()).padStart(2, "0")} ${String(now.getHours()).padStart(2, "0")}:${String(now.getMinutes()).padStart(2, "0")}`;

      const newOrder = {
        id: Date.now(),
        transaction_id: txId,
        total_amount: amount,
        merchant_name: MERCHANT_NAME,
        status: "PENDING",
        date: dateFormatted,
        address,
        phone,
        items,
        qr,
        qr_url: qrUrl,
        checkout_url: checkoutUrl,
        md5,
      };

      const data = await readData();
      data.orders = data.orders || [];
      data.orders.push(newOrder);
      await writeData(data);

      return sendJson(res, 201, {
        success: true,
        order: newOrder,
      });
    }

    if (req.method === "GET" && pathname.startsWith("/payments/check/")) {
      const txId = pathname.replace("/payments/check/", "").trim();
      const data = await readData();
      const order = (data.orders || []).find((o) => o.transaction_id === txId);

      if (!order) {
        return sendJson(res, 404, { error: "Order not found" });
      }

      if (order.status === "PAID") {
        return sendJson(res, 200, {
          status: "PAID",
          transaction_id: txId,
          amount: order.total_amount,
        });
      }

      if (PAYMENT_MODE === "anajakpay") {
        try {
          const checkUrl = `${ANAJAKPAY_BASE_URL}/${ANAJAKPAY_PROFILE_ID}/payment-gateway/v1/payments/check-transv2-khqrcc`;
          const checkHash = crypto
            .createHash("sha1")
            .update(`${ANAJAKPAY_SECRET}${txId}`)
            .digest("hex");
          const checkBody = new URLSearchParams({
            transaction_id: txId,
            hash: checkHash,
          });

          const resp = await fetch(checkUrl, {
            method: "POST",
            headers: { "Content-Type": "application/x-www-form-urlencoded" },
            body: checkBody,
            signal: AbortSignal.timeout(4000),
          });

          if (resp.ok) {
            const checkResult = await resp.json();
            const remoteStatus = String(
              checkResult.data?.status || "",
            ).toLowerCase();
            if (
              checkResult.responseCode === 0 &&
              ["success", "paid", "completed"].includes(remoteStatus)
            ) {
              order.status = "PAID";
              await writeData(data);
              return sendJson(res, 200, {
                status: "PAID",
                transaction_id: txId,
                amount: checkResult.data?.amount || order.total_amount,
              });
            }
          }
        } catch {}
      }

      return sendJson(res, 200, {
        status: order.status,
        transaction_id: txId,
        amount: order.total_amount,
      });
    }

    if (req.method === "POST" && pathname === "/payments/webhook") {
      const body = await parseBody(req);
      const txId = body.transaction_id || body.tx_id;

      if (txId) {
        const data = await readData();
        const order = (data.orders || []).find(
          (o) => o.transaction_id === txId,
        );
        if (order) {
          order.status = "PAID";
          await writeData(data);
        }
      }

      return sendJson(res, 200, {
        responseCode: 0,
        responseMessage: "Success",
      });
    }

    if (req.method === "POST" && pathname === "/payments/confirm") {
      const body = await parseBody(req);
      const txId = body.transaction_id;

      if (!txId) {
        return sendJson(res, 400, { error: "transaction_id is required" });
      }

      const data = await readData();
      const order = (data.orders || []).find((o) => o.transaction_id === txId);

      if (!order) {
        return sendJson(res, 404, { error: "Order not found" });
      }

      order.status = "PAID";
      await writeData(data);

      return sendJson(res, 200, {
        success: true,
        status: "PAID",
        transaction_id: txId,
        amount: order.total_amount,
      });
    }

    sendJson(res, 404, { error: "Not found" });
  } catch (err) {
    sendJson(res, 500, { error: err.message || "Internal server error" });
  }
}

export function startServer(port = PORT) {
  const server = http.createServer(handleRequest);
  return new Promise((resolve, reject) => {
    server.listen(port, () => {
      resolve(server);
    });
    server.on("error", reject);
  });
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  startServer(PORT).then(() => {
    console.log(`[ANAJAK STYLE Backend] Running on http://localhost:${PORT}`);
  });
}
