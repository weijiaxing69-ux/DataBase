# 成员4会员前端

本目录实现 V1.4 中 membership 的 14 个 Vue 路由，并补充余额退款申请、服务申诉跟踪和实名审核留痕 3 个页面，页面通过 `src/api.js` 调用成员4 FastAPI 接口。

```powershell
npm install
npm run dev
```

默认开发服务器会将 `/api/v1` 请求代理到 `http://127.0.0.1:8000`；也可设置 `VITE_API_BASE_URL`。退款和申诉依赖 `database/migrations/20261119_member4_self_service.sql`；实名审核留痕与新人券依赖 `database/migrations/20261122_member4_verification_and_registration_reward.sql`。执行迁移后，注册会在同一事务中发放一张课程演示新人券；审核历史记录审核人、前后状态、时间和说明。登录令牌只保存在当前浏览器 localStorage；服务端仍会逐请求校验账号状态、角色权限和资源归属。页面隐藏密文、哈希和令牌字段，并显示服务端返回的脱敏联系方式。
