# 04 — Referensi Kontrak API, Payload & Response

**Navigasi:** [Index (README)](./README.md) | [01. Lifecycle & Auto-Sync](./01-lifecycle-and-auto-sync.md) | [02. Pull & Image Storage](./02-pull-and-image-storage.md) | [03. Push & Manual Sync](./03-push-and-manual-sync.md) | **04. API Contracts & Payloads**

---

## 1. Endpoint Cloud POS API (`SyncApiService` — `authDio`, `BASEURL_POS`)

### 1.1 Check Outlet Suspend
- **Method & Path**: `GET /outlet/v1/outlet-info`
- **Response (`OutletInfoResponse`)**:
  ```json
  {
    "isSuspended": false
  }
  ```
- **Efek Lokal**: Memperbarui `tableOutletSetting.isSuspended` (`id = 1`) dan memancarkan `OutletSuspendedEvent` / `OutletUnsuspendedEvent`.

### 1.2 Pull Incremental (`force == false`)
- **Method & Path**: `POST /pos/initial-data`
- **Request (`SyncPayload`)**:
  ```json
  {
    "appVersion": "1",
    "serverTime": "2026-12-31T10:00:00.000Z"
  }
  ```
- **Response (`InitialDataV1Response`)**: Defensif — memuat `serverTime`, `outletSetting`, list core (`taxes`, `users`, `tables`, `areas`, `areaToUsers`, `customers`, `salesTypes`, `discounts`, `paymentMethods`), serta optional list product & promo bila dikembalikan oleh backend.

### 1.3 Pull Full Sync (`force == true`) — 3 Endpoint Paralel
Ketiga endpoint dipanggil paralel dengan request body:
```json
{
  "appVersion": "1",
  "serverTime": null
}
```
1. **`POST /pos/initial-data/v2`** → `InitialDataResponse` (`outletSetting`, `taxes`, `users`, `tables`, `areas`, `areaToUsers`, `customers`, `salesTypes`, `discounts`, `paymentMethods`, `serverTime`).
2. **`POST /pos/initial-data/product`** → `InitialDataProductResponse` (`products`, `variants`, `categories`, `productToCategories`, `productToUsers`, `modifiers`, `modifierItems`, `productToModifiers`, `priceList`, `priceLevelItems`, `priceLevels`, `employees`, `commisionProductToEmployeeRels`, `productTieredPrices`, `comboSetSlots`, `comboSetSlotItems`).
3. **`POST /pos/initial-data/promo`** → `InitialDataPromoResponse` (`promos`, `promoExtensions`, `promoCombined`, `promoToOutletRels`, `promoToPaymentMethodRels`, `promoToSalesTypeRels`, `promoProductTerms`, `promoProductVariantTerms`, `promoProductRewards`, `promoProductVariantRewards`).

### 1.4 Push Batch / Single Data
- **Method & Path**: `POST /sync/version2`
- **Request (`SyncPushPayload`)**:
  ```json
  {
    "customers": [],
    "orders": [],
    "orderLogs": [],
    "shiftSessions": [],
    "qrisHistories": [],
    "appVersion": "1"
  }
  ```
  - Dikirim terpisah per domain oleh masing-masing handler (`customers`, `orders` + `orderLogs`, `shiftSessions`).
  - **Key khusus sesuai kontrak backend**:
    - `lines[].commisions` (satu huruf `s`).
    - `orders[].status`: `'voided'` dipetakan menjadi `'cancelled'`.
    - `orders[].orderSource`: `404` (`LinkOrder`) dipetakan menjadi `2` (`TokoLuna`).
    - `lines` dengan `lineType == 'combo_set_item'` dikelompokkan ke dalam `comboSets[]` pada parent line.
    - `shiftSessions[].spendMoney` diisi dari `totalExpenses` (fallback `spendMoney`), `depositMoney` dari `totalDeposits`.
- **Response (`SyncPushResponse`)**:
  ```json
  {
    "orderIds": ["uuid-1"],
    "orderLogIds": ["uuid-2"]
  }
  ```

### 1.5 Validate Sync Orders
- **Method & Path**: `POST /sync/validate-order`
- **Request (`SyncValidateOrderPayload`)**:
  ```json
  {
    "orders": [
      {
        "id": "uuid",
        "status": "settled",
        "cancelledBeforeClosed": false
      }
    ],
    "appVersion": "1"
  }
  ```
- **Response (`SyncValidateOrderResponse`)**:
  ```json
  {
    "unexistOrderIds": ["uuid-1"]
  }
  ```

---

## 2. Endpoint Cloud LunaOne API (`SyncLunaoneApiService` — `lunaoneDio`, `BASEURL_LUNAONE`)

### 2.1 Update QRIS Invoice Number
- **Method & Path**: `POST /pos/payment-transaction/update/invoice-number`
- **Prasyarat**: `auth.haveLunaone() == true` serta `companyId` & `outletId` tersedia di `ActiveOutletPreferences`.
- **Request (`SyncQrisLunaonePayload`)**:
  ```json
  {
    "tenantId": 10,
    "outletId": 20,
    "updatePayloads": [
      {
        "paymentTransactionId": "qris-history-id",
        "orderNumber": "INV-001"
      }
    ]
  }
  ```
- **Response (`SyncQrisLunaoneResponse`)**:
  ```json
  {
    "qrisHistoryIds": ["qris-history-id"]
  }
  ```
