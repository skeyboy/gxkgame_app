# gxkgame.com API 逆向与加解密分析

> 目标站点：`https://gxkgame.com`（游戏更新库，Vite + React SPA，后端 ASP.NET Core）
> 结论先行：**接口未签名；敏感字段用前端硬编码密钥做 AES-256-CBC 逐字段加密，可无损还原为明文。**

## 1. 站点与请求链路

| 项 | 值 |
|---|---|
| 入口 | `GET /` → `/assets/index-jlSIw-Ft.js`（懒加载 68 个 JS chunk） |
| 接口基址 | 同源 `/api`（axios 实例 `baseURL: "/api"`，timeout 420s） |
| 鉴权 | `Authorization: Bearer <token>`，仅此一个自定义头；无时间戳 / nonce / 签名 |
| 响应包裹 | `{ code, message, data }`，`code: 0` 成功，`code: 1` 业务失败，`401` 为未登录 |
| 分页 | `page`(1-based) + `pageSize`；`/game/list` 服务端钳制 `pageSize ≤ 20`，`/game/noteList` 不钳制 |
| 错误响应 | 参数校验失败返回 ASP.NET `ValidationProblemDetails`（`status: 400`）；未知路径 404 且 body 为 `null` |

## 2. 加密规范（逆向自 `assets/crypt-BuNAf9OA.js`）

`crypt-*.js` 是打包后的 CryptoJS，末尾定义类 `Qr`（`encryptHtml` / `decryptHtml`）并实例化为单例导出：

```js
class Qr {
  constructor(key, iv) { this.key = key; this.iv = iv; }
  encryptHtml(q) { /* AES.encrypt(q, key, { iv, mode: CBC, padding: Pkcs7 }) */ }
  decryptHtml(q) { /* AES.decrypt(q, key, { iv, mode: CBC, padding: Pkcs7 }).toString(Utf8) */ }
}
const Mr = new Qr(
  "W3+vDU7PIu/Pj0mL4M/GQfsyFTsqvn/LMsjZ2Di38rA=", // key: Base64 -> 32 bytes
  "MDmhg+JBqZ9Z0AwIDEeeGA==",                     // iv : Base64 -> 16 bytes
);
```

| 参数 | 值 |
|---|---|
| 算法 | AES-256-CBC |
| 填充 | PKCS#7 |
| key（Base64） | `W3+vDU7PIu/Pj0mL4M/GQfsyFTsqvn/LMsjZ2Di38rA=` |
| iv（Base64） | `MDmhg+JBqZ9Z0AwIDEeeGA==` |
| 密文编码 | 标准 Base64（带 `=`） |
| 明文编码 | UTF-8 |
| 生效范围 | **逐字段**：仅部分字符串字段是密文，JSON 外壳与数字/布尔字段是明文 |
| 确定性 | 是。IV 固定且不随机，相同明文恒得相同密文（`"True"` 恒为 `BWEytLeADvK/qZvhssRw/Q==`） |

机器可读规范与 8 组已回环校验的测试向量见 [`data/crypto-spec.json`](data/crypto-spec.json)。

### 2.1 字段密文判定启发式

1. 字符串匹配 `^[A-Za-z0-9+/]+={0,2}$` 且长度能被 4 整除；
2. Base64 解码后长度非 0 且为 16 的倍数；
3. AES 解密 + 去填充成功，且结果是无控制字符的合法 UTF-8。

满足则替换为明文，否则原样保留（兼容“同名字段在 A 路由是密文、B 路由是明文”的混合场景）。

### 2.2 加密字段清单

- **响应密文字段**：`title` `titleId` `categoryName` `imglink` `publishDate` `visible` `code`(解压码) `realCode` `downLink` `downLinkKQ` `downLinkXL` `content` `contents`(富文本 HTML) `thumbnail` `author` `ispan` `extCode` `downloadCount` `noteId` `isTop` `createTime` `userId` `summary`
- **响应明文字段**：`articleId` `categoryId` `isAdult` `isFav` `readTimes` `type` `isMember` `isPermanent`、分页元数据、`code`/`message` 外层
- **请求加密字段**：登录 `Password`、注册 `password`、重置密码 `newPassword`（均为 AES 后 Base64 提交）
- **前端本地存储**：`localStorage.userInfo`、`localStorage.game_purchased_<articleId>`（同一对 key/iv）

### 2.3 明文路由与密文路由

同一份详情数据有两条路由：

| 路由 | 返回 |
|---|---|
| `GET /api/game/{articleId}?userId=0&type=1` | 敏感字段为密文，需字段解密 |
| `GET /api/game/getDetailById?id={articleId}` | **整条明文**，无需解密（参数名必须是 `id`） |

### 2.4 样例对照

- 原始密文响应：[`data/sample_raw.json`](data/sample_raw.json)（6739 B）
- 全量解码结果：[`data/sample_decoded.json`](data/sample_decoded.json)

| 字段 | 原始 | 解码后 |
|---|---|---|
| `title` | `LXbvEu1ZMLymRonTJINAgj+p6TC2…` | `黑神话: 悟空 v1.0.21 【136GB】` |
| `categoryName` | `jRrXw203W8FvIydxuE4rP8sOJcE2…` | `角色扮演,动作游戏` |
| `code` | `LgegYi8Ye4+Qw4n2nVPDHw==` | `gxkg` |
| `publishDate` | `zBx7qbnbQh1aVM8CrOH16vbAKDxF…` | `Sunday, November 29, 2026` |
| `downLink` | `rHRtEMcFxYPRnnYI9wW4eCGaXWXL…` | `https://pan.baidu.com/s/1LKZPQzWfLpXlgXKZCD86rQ?pwd=gxkg` |
| `downLinkKQ` | `cJdHacFTkSakuoAHF/nuHTrUdc9dj…` | `https://pan.quark.cn/s/a396273e3a8c?pwd=3Vkq` |
| `contents` | 5504 字符密文 | 2866 字符 HTML 正文 |

### 2.5 安全评价

- key/iv 硬编码在前端，仅属于**混淆**，不构成机密性；固定 IV 还带来确定性密文可等值比对、可重放。
- 全站仅一对 key/iv，无轮换、无按用户派生。

## 3. 接口清单（已梳理）

完整机器可读规格见 [`data/api-endpoints.json`](data/api-endpoints.json)。核心端点：

| 端点 | 方法 | 鉴权 | 说明 |
|---|---|---|---|
| `/game/list` | GET | 否 | 列表；`page` `pageSize(≤20)` `keyword` `cateId` `type` |
| `/game/{articleId}?userId=&type=` | GET | 否 | 详情（密文字段） |
| `/game/getDetailById?id=` | GET | 否 | 详情（全明文） |
| `/game/sta` | GET | 否 | 今日/昨日/近 30 天下载榜 |
| `/game/todayCount` | GET | 否 | 当日统计 |
| `/game/noteList` | GET | 否 | 留言列表；`page` `pageSize` `type` `visible` |
| `/Game/topicList` | GET | 否 | 专题列表 |
| `/auth/login` | POST | 否 | `{Email, Password: AES}` → `data.token` + 用户信息 |
| `/auth/register` `/auth/sendRegisterCode` `/auth/resetPassword` `/auth/sendResetCode` | POST | 否 | 注册/验证码/重置密码 |
| `/auth/userInfo?id=` | GET | 是 | 当前用户 |
| `/game/fetchUrl` `/Game/fetchPanLink` `/game/saveDownloadLog` | GET/POST | 是 | 下载地址校验与日志 |
| `/UserActivity/*` | GET/POST | 是 | 积分、签到、抽奖、兑换码 |
| `/WechatPay/*` | POST/GET | 是 | 会员/单游戏下单、状态、订单列表 |

## 4. 已落地的工程映射

| 逆向结论 | 在 `gxk_network` 中的实现 |
|---|---|
| AES-256-CBC + 固定 key/iv | `gxk_core` 的 `FieldCipher`（pointycastle 实现） |
| 响应逐字段密文 | `FieldDecryptInterceptor`：Dio 响应拦截器对 JSON 每个字符串值尝试解密 |
| 请求密码加密 | `AuthRepositoryImpl.login` 内 `cipher.encrypt(password)` 后写入 `LoginRequestDto` |
| Bearer token | `AuthInterceptor` 从 `TokenProvider` 读取 token 注入 `Authorization` |
| `/game/list` pageSize ≤ 20 | `GameRepositoryImpl` 请求前钳制，并在契约层文档注明 |
| 明文/密文双路由 | 仅采用密文路由作为主路径；`getDetailById` 作为兜底测试向量 |
