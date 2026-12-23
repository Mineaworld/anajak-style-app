import assert from 'node:assert/strict';
import { crc16, generateBakongKhqr, startServer } from './server.js';

console.log('=== ANAJAK STYLE Backend Test Suite ===');

// 1. Test CRC-16 CCITT
const knownKhqrWithoutCrc =
  '00020101021129120008test@dev5204599953031165802KH5913Test Merchant6010Phnom Penh6304';
const expectedCrc = '8C7E';
const actualCrc = crc16(knownKhqrWithoutCrc);
assert.equal(actualCrc, expectedCrc, `CRC-16 mismatch: expected ${expectedCrc}, got ${actualCrc}`);
console.log('✔ CRC-16/CCITT calculation verified against NBC test vector');

// 2. Test generateBakongKhqr
const generatedQr = generateBakongKhqr({
  merchantId: 'anajakstyle@aba',
  merchantName: 'ANAJAK STYLE',
  merchantCity: 'Phnom Penh',
  amount: 140.0,
  currency: '840',
  transactionId: 'QR_TEST_123',
});

assert.ok(generatedQr.startsWith('000201010212'), 'KHQR must start with 000201010212 (Dynamic QR)');
assert.ok(generatedQr.includes('ANAJAK STYLE'), 'KHQR must include merchant name');
assert.ok(generatedQr.includes('5406140.00'), 'KHQR must include formatted amount Tag 54');
assert.ok(generatedQr.includes('5303840'), 'KHQR must include USD currency 840');
assert.ok(generatedQr.includes('6304'), 'KHQR must include CRC tag 6304');
const qrBodyWithoutCrc = generatedQr.slice(0, -4);
const qrCrc = generatedQr.slice(-4);
assert.equal(crc16(qrBodyWithoutCrc), qrCrc, 'KHQR embedded CRC must match calculation');
console.log('✔ Local EMVCo Bakong KHQR generator format and checksum verified');

// 3. Boot server on ephemeral port and test REST API
const testPort = 3099;
const server = await startServer(testPort);
const baseUrl = `http://localhost:${testPort}`;
console.log(`✔ Test server started on ${baseUrl}`);

try {
  // Test GET /products
  const resProducts = await fetch(`${baseUrl}/products`);
  assert.equal(resProducts.status, 200);
  const products = await resProducts.json();
  assert.ok(Array.isArray(products));
  assert.ok(products.length >= 10, 'Expected at least 10 products');
  assert.ok(products.some(p => p.category === 'sneakers'));
  assert.ok(products.some(p => p.category === 'watches'));
  assert.ok(products.some(p => p.category === 'streetwear'));
  assert.ok(products.some(p => p.category === 'hoodies'));
  console.log(`✔ GET /products returned ${products.length} fashion products across all categories`);

  // Test GET /products?category=sneakers
  const resSneakers = await fetch(`${baseUrl}/products?category=sneakers`);
  const sneakers = await resSneakers.json();
  assert.ok(sneakers.length > 0);
  assert.ok(sneakers.every(p => p.category === 'sneakers'));
  console.log(`✔ GET /products?category=sneakers correctly filtered ${sneakers.length} sneakers`);

  // Test GET /products?q=jordan
  const resSearch = await fetch(`${baseUrl}/products?q=jordan`);
  const searchResults = await resSearch.json();
  assert.ok(searchResults.length > 0);
  assert.ok(searchResults[0].title.toLowerCase().includes('jordan'));
  console.log(`✔ GET /products?q=jordan search returned matching item`);

  // Test POST /auth/login with valid demo user
  const resLogin = await fetch(`${baseUrl}/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username: 'minea', password: '123456' }),
  });
  assert.equal(resLogin.status, 200);
  const loginData = await resLogin.json();
  assert.ok(loginData.token);
  assert.equal(loginData.user.username, 'minea');
  console.log('✔ POST /auth/login authenticated demo user successfully');

  // Test POST /auth/login with wrong password for minea
  const resLoginWrongPass = await fetch(`${baseUrl}/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username: 'minea', password: 'wrongpassword' }),
  });
  assert.equal(resLoginWrongPass.status, 401);
  console.log('✔ POST /auth/login rejected incorrect password with 401');

  // Test POST /auth/login with missing creds
  const resLoginFail = await fetch(`${baseUrl}/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({}),
  });
  assert.equal(resLoginFail.status, 400);
  console.log('✔ POST /auth/login rejected empty credentials with 400');

  // Test GET /auth/profile
  const resProfile = await fetch(`${baseUrl}/auth/profile`);
  assert.equal(resProfile.status, 200);
  const profile = await resProfile.json();
  assert.ok(profile.username);
  console.log('✔ GET /auth/profile returned profile details');

  const resProfileMinea = await fetch(`${baseUrl}/auth/profile?username=minea`);
  assert.equal(resProfileMinea.status, 200);
  const profileMinea = await resProfileMinea.json();
  assert.equal(profileMinea.username, 'minea');
  console.log('✔ GET /auth/profile?username=minea returned specific user details');

  // Test POST /auth/register (new user sign up + duplicate check)
  const testUsername = `testuser_${Date.now()}`;
  const resRegister = await fetch(`${baseUrl}/auth/register`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      username: testUsername,
      password: 'password123',
      name: 'Sokha Chan',
      phone: '012 999 888',
      address: 'BKK1, Chamkarmon, Phnom Penh',
    }),
  });
  assert.equal(resRegister.status, 201);
  const registerData = await resRegister.json();
  assert.ok(registerData.token);
  assert.equal(registerData.user.username, testUsername);
  assert.equal(registerData.user.name, 'Sokha Chan');
  console.log(`✔ POST /auth/register created new user ${testUsername}`);

  const resRegisterDup = await fetch(`${baseUrl}/auth/register`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      username: testUsername,
      password: 'password123',
    }),
  });
  assert.equal(resRegisterDup.status, 409);
  console.log('✔ POST /auth/register rejected duplicate username with 409');

  // Test GET /orders
  const resOrders = await fetch(`${baseUrl}/orders`);
  assert.equal(resOrders.status, 200);
  const orders = await resOrders.json();
  assert.ok(Array.isArray(orders));
  console.log(`✔ GET /orders returned ${orders.length} orders`);

  // Test POST /orders
  const resCreateOrder = await fetch(`${baseUrl}/orders`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      amount: 140.0,
      remark: 'Test order Jordan 1',
      items: [
        { product_id: 1, title: 'Nike Air Jordan 1 Low OG', price: 140.0, quantity: 1, size: '42', color: 'Black/White' },
      ],
      address: 'St. 2004, Sen Sok, Phnom Penh',
      phone: '012 345 678',
    }),
  });
  assert.equal(resCreateOrder.status, 201);
  const createOrderData = await resCreateOrder.json();
  assert.ok(createOrderData.success);
  const order = createOrderData.order;
  assert.ok(order.transaction_id.startsWith('QR_'));
  assert.equal(order.status, 'PENDING');
  assert.ok(order.qr);
  assert.ok(order.md5);
  console.log(`✔ POST /orders created order with transaction_id: ${order.transaction_id}`);

  // Test GET /payments/check/:transactionId (pending)
  const resCheckPending = await fetch(`${baseUrl}/payments/check/${order.transaction_id}`);
  assert.equal(resCheckPending.status, 200);
  const checkPendingData = await resCheckPending.json();
  assert.equal(checkPendingData.transaction_id, order.transaction_id);
  console.log('✔ GET /payments/check/:txId returned status for pending order');

  // Test POST /payments/webhook
  const resWebhook = await fetch(`${baseUrl}/payments/webhook`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ transaction_id: order.transaction_id }),
  });
  assert.equal(resWebhook.status, 200);
  const webhookData = await resWebhook.json();
  assert.equal(webhookData.responseCode, 0);
  console.log('✔ POST /payments/webhook marked order as PAID');

  // Test GET /payments/check/:transactionId (now PAID via webhook)
  const resCheckPaid = await fetch(`${baseUrl}/payments/check/${order.transaction_id}`);
  assert.equal(resCheckPaid.status, 200);
  const checkPaidData = await resCheckPaid.json();
  assert.equal(checkPaidData.status, 'PAID');
  console.log('✔ GET /payments/check/:txId verified order status is now PAID');

  // Test POST /payments/confirm (demo 1-click confirmation)
  const resConfirm = await fetch(`${baseUrl}/payments/confirm`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ transaction_id: order.transaction_id }),
  });
  assert.equal(resConfirm.status, 200);
  const confirmData = await resConfirm.json();
  assert.equal(confirmData.status, 'PAID');
  console.log('✔ POST /payments/confirm confirmed order to PAID');

  // Clean up created test order from data.json to keep tests idempotent
  const fs = await import('node:fs/promises');
  const path = await import('node:path');
  const { fileURLToPath } = await import('node:url');
  const dataFile = path.join(path.dirname(fileURLToPath(import.meta.url)), 'data.json');
  try {
    const rawData = await fs.readFile(dataFile, 'utf8');
    const parsedData = JSON.parse(rawData);
    parsedData.orders = (parsedData.orders || []).filter(o => o.transaction_id !== order.transaction_id);
    parsedData.users = (parsedData.users || []).filter(u => u.username !== testUsername);
    await fs.writeFile(dataFile, JSON.stringify(parsedData, null, 2), 'utf8');
    console.log('✔ Cleaned up test order from data.json (idempotent state preserved)');
  } catch {}

  console.log('\nAll backend integration tests passed successfully (100%)!');
} finally {
  server.close();
}
