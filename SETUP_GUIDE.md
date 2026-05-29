# 罗氏宗亲会网站 - 完整设置指南

## 📋 目录

1. [第一步：在 Supabase 中执行 SQL 脚本](#第一步在-supabase-中执行-sql-脚本)
2. [第二步：配置 Supabase 连接](#第二步配置-supabase-连接)
3. [第三步：创建存储桶](#第三步创建存储桶)
4. [第四步：设置第一个超级管理员](#第四步设置第一个超级管理员)
5. [第五步：测试功能](#第五步测试功能)
6. [常见问题](#常见问题)

---

## 🎯 第一步：在 Supabase 中执行 SQL 脚本

### 1.1 登录 Supabase

访问 https://supabase.com 并登录你的账号。

### 1.2 打开 SQL Editor

1. 在左侧菜单点击 **SQL Editor**
2. 点击 **New Query** 创建新查询

### 1.3 复制并执行 SQL

1. 打开项目目录中的 `supabase_setup.sql` 文件
2. 复制全部内容
3. 粘贴到 SQL Editor 中
4. 点击 **Run** 执行

> ✅ 执行成功后会看到：
> - 创建了多个表
> - 设置了 RLS 策略
> - 插入了示例家谱数据

---

## 🔑 第二步：配置 Supabase 连接

### 2.1 获取 API 信息

1. 在左侧菜单点击 **Project Settings** → **API**
2. 复制以下信息：
   - **URL**: `https://xxxxx.supabase.co`
   - **anon public`: 以 `eyJhbGciOiJIUzI1...` 开头的长字符串

### 2.2 修改配置文件

1. 打开 `js/supabase-config.js`
2. 找到这两行：

```javascript
const SUPABASE_URL = 'YOUR_SUPABASE_URL';
const SUPABASE_ANON_KEY = 'YOUR_SUPABASE_ANON_KEY';
```

3. 替换为你的真实信息，例如：

```javascript
const SUPABASE_URL = 'https://abcdefghijklmnopq.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
```

4. 保存文件

---

## 📦 第三步：创建存储桶

### 3.1 进入 Storage 页面

1. 左侧菜单点击 **Storage**
2. 点击 **New bucket**

### 3.2 创建存储桶

按顺序创建以下存储桶：

| 存储桶名称 | 用途 | 访问级别 |
|------------|------|----------|
| `avatars` | 用户头像 | Public |
| `member-photos` | 家谱成员照片 | Public |
| `news-images` | 新闻图片 | Public |

---

## 👑 第四步：设置第一个超级管理员

### 4.1 注册一个账号

1. 在浏览器打开 `http://localhost:8080/auth.html`
2. 点击 **注册** 标签
3. 填写信息并注册

### 4.2 获取用户 ID

1. 进入 Supabase Dashboard
2. 左侧菜单点击 **Authentication** → **Users**
3. 找到刚注册的用户，复制其 **User ID** (UUID 格式)

### 4.3 更新用户角色

1. 进入 **SQL Editor**
2. 新建查询并执行以下 SQL：

```sql
UPDATE user_profiles 
SET role = 'super_admin', 
    is_approved_member = true
WHERE id = '你的用户ID';
```

> ⚠️ **重要**：将 `你的用户ID` 替换为刚才复制的真实 ID

### 4.4 验证

1. 退出登录并重新登录
2. 现在你就是超级管理员了！

---

## ✅ 第五步：测试功能

### 5.1 测试登录

- ✅ 访问 `auth.html`，使用刚才的账号登录
- ✅ 应该能正常跳转到首页

### 5.2 测试家谱查询

- ✅ 访问 `family.html`
- ✅ 游客只能看到公开信息 (visibility_level = 1)
- ✅ 登录会员可以看到更详细信息

### 5.3 （可选）继续开发后台

接下来我可以帮你创建：
- 家谱管理后台
- 新闻发布后台
- 会员审核后台
- 等

---

## ❓ 常见问题

### Q1: SQL 执行报错怎么办？

**A**: 检查错误信息，通常是：
- 表已存在 → 删除旧表重新执行
- 权限问题 → 确认使用的是 Service Role

### Q2: 无法注册用户？

**A**: 检查以下几点：
1. 确认 `supabase-config.js` 配置正确
2. 浏览器控制台 (F12) 看是否有错误
3. 检查 Supabase 的 Email Confirmation 是开启还是关闭

### Q3: 如何关闭邮箱验证（测试用）？

**A**: 在 Supabase 中：
- Authentication → Providers → Email
- 关闭 `Confirm email` 开关

### Q4: 数据怎么备份？

**A**: 
- 在 Supabase → Settings → Database → Backups
- 可以下载备份
- 或者定期导出 SQL

---

## 📞 需要帮助？

1. 检查浏览器控制台 (F12) 的错误信息
2. 查看 Supabase 文档: https://supabase.com/docs
3. 联系开发者

---

**设置完成后，网站将拥有完整的用户系统和权限控制！** 🎉

**下一步**：运行 `python -m http.server 8080` 访问 `http://localhost:8080` 开始使用！
