# 罗氏家谱网站 - Supabase 设置指南

## 目录

1. [项目概述](#项目概述)
2. [创建 Supabase 项目](#创建-supabase-项目)
3. [数据库设置](#数据库设置)
4. [权限系统说明](#权限系统说明)
5. [存储设置](#存储设置)
6. [前端集成](#前端集成)
7. [初始化超级管理员](#初始化超级管理员)

***

## 项目概述

这个 Supabase 设置将实现以下功能：

| 功能        | 说明                    |
| --------- | --------------------- |
| 用户注册与会员申请 | 用户可以注册并申请成为宗亲会会员      |
| 会员审核系统    | 管理员审核会员申请，批准后会员获得更多权限 |
| 家谱谱系查询    | 不同权限级别看到不同详细程度的信息     |
| 家谱管理员     | 可以在线维护家谱信息            |
| 新闻发布      | 新闻管理员可以发布新闻公告         |

***

## 创建 Supabase 项目

### 步骤 1: 注册并创建新项目

1. 访问 <https://supabase.com>
2. 注册账号并登录
3. 点击 "New Project" 创建新项目
4. 填写项目信息：
   - **Name**: `罗氏家谱` 或 \`Luo Family Genealogy
   - **Database Password**: 设置一个强密码（保存好！）
   - **Region**: 选择离你最近的区域（建议选择亚太区域）

!\[创建新项目]\(https\://supabase.com/docs/img/guides/database/new-project.png null)

### 步骤 2: 获取项目凭证

项目创建完成后，进入项目设置：

1. 进入 **Settings** > **API**
2. 记录以下信息（稍后需要用到）：
   - **Project URL** (项目 URL)
   - **anon public** (匿名公钥)

***

## 数据库设置

### 步骤 1: 运行 SQL 脚本

1. 在 Supabase Dashboard 进入 **SQL Editor**
2. 点击 **New Query**
3. 打开项目中的 `supabase_setup.sql` 文件
4. 复制全部 SQL 代码
5. 粘贴到 SQL Editor 中
6. 点击 **Run** 执行

### 步骤 2: 验证表创建

执行完 SQL 后，在 **Table Editor** 中应该能看到以下表：

- `user_profiles` - 用户资料表
- `family_members` - 家谱成员表
- `family_relations` - 成员关系表
- `news` - 新闻表
- `news_categories` - 新闻分类表
- `news_category_relations` - 新闻分类关联表
- `membership_applications` - 会员申请表

***

## 权限系统说明

### 用户角色级别

| 角色               | 权限描述         |
| ---------------- | ------------ |
| guest            | 访客，只能查看公开信息  |
| member           | 会员，可查看会员级信息  |
| genealogy\_admin | 家谱管理员，可管理家谱  |
| news\_admin      | 新闻管理员，可发布新闻  |
| super\_admin     | 超级管理员，拥有所有权限 |

### 家谱信息可见级别

| 级别      | 可见人群   | 可查看信息          |
| ------- | ------ | -------------- |
| 1 (公开)  | 所有人    | 姓名、世代、基本关系     |
| 2 (会员)  | 会员及以上  | + 出生日期、出生地、简介等 |
| 3 (管理员) | 管理员及以上 | + 联系方式、详细信息等   |

### RLS (Row Level Security) 策略

已自动创建的 RLS 策略确保：

- 只有授权用户才能访问对应权限的信息
- 未授权用户无法越权访问
- 管理员可以管理对应模块数据

***

## 存储设置

### 创建存储桶

在 **Storage** 中创建以下存储桶：

1. **avatars** - 用户头像
2. **member-photos** - 家谱成员照片
3. **news-images** - 新闻图片

### 设置存储桶权限

为每个存储桶设置适当的 RLS 策略：

#### avatars 存储桶策略：

- \*\*Everyone can view avatars
  - Policy name: `Public Access`
  - Allowed operation: `SELECT`
  - Policy definition: `true`
- **Users can upload their own avatar**
  - Policy name: `Authenticated upload`
  - Allowed operation: `INSERT`
  - Policy definition: `(auth.uid() IS NOT NULL)`

#### member-photos 存储桶策略：

- **Everyone can view public photos**
  - Policy name: `Public view`
  - Allowed operation: `SELECT`
  - Policy definition: `true`
- **Genealogy admins can manage photos**
  - Policy name: `Admin manage`
  - Allowed operation: `ALL`
  - Policy definition: `EXISTS (SELECT 1 FROM user_profiles WHERE id = auth.uid() AND role IN ('genealogy_admin', 'super_admin')`

#### news-images 存储桶策略：

- **Everyone can view news images**
  - Policy name: `Public view`
  - Allowed operation: `SELECT`
  - Policy definition: `true`
- **News admins can manage images**
  - Policy name: `Admin manage`
  - Allowed operation: `ALL`
  - Policy definition: `EXISTS (SELECT 1 FROM user_profiles WHERE id = auth.uid() AND role IN ('news_admin', 'super_admin')`

***

## 前端集成

### 1. 安装 Supabase 客户端

```bash
npm install @supabase/supabase-js
```

### 2. 初始化 Supabase 客户端

```javascript
import { createClient } from '@supabase/supabase-js'

const supabaseUrl = 'YOUR_PROJECT_URL'
const supabaseAnonKey = 'YOUR_ANON_KEY'

export const supabase = createClient(supabaseUrl, supabaseAnonKey)
```

### 3. 常见操作示例

#### 用户注册

```javascript
const { data, error } = await supabase.auth.signUp({
  email: 'user@example.com',
  password: 'password123'
})
```

#### 用户登录

```javascript
const { data, error } = await supabase.auth.signInWithPassword({
  email: 'user@example.com',
  password: 'password123'
})
```

#### 提交会员申请

```javascript
const { data, error } = await supabase
  .from('membership_applications')
  .insert([{ user_id: (await supabase.auth.getUser()).data.user?.id }])
```

#### 查询家谱成员

```javascript
// 获取家谱成员
const { data: members, error } = await supabase
  .from('family_members')
  .select('*, family_relations!family_relations_parent_id_fkey(*)')
  .order('generation', { ascending: true })
```

#### 发布新闻

```javascript
const { data, error } = await supabase
  .from('news')
  .insert([{
    title: '新闻标题', content: '新闻内容', is_published: true, published_at: new Date() }])
```

***

## 初始化超级管理员

### 步骤 1: 注册第一个用户

1. 在前端注册一个账号（这个账号将成为超级管理员）
2. 确认邮箱（如果启用了邮箱确认）

### 步骤 2: 获取用户 UUID

1. 在 Supabase Dashboard 进入 **Authentication** > **Users**
2. 找到刚注册的用户
3. 复制用户的 UUID

### 步骤 3: 设置为超级管理员

1. 进入 **SQL Editor**
2. 运行以下 SQL（替换为实际的用户 UUID）：

```sql
UPDATE user_profiles 
SET role = 'super_admin', is_approved_member = true
WHERE id = 'your-user-uuid-here';
```

***

## 开发建议

### 1. 启用邮箱确认

在 **Authentication** > **Providers** > **Email** 中：

- 开启 **Confirm email**
- 配置 SMTP 服务器（可选，用于发送确认邮件）

### 2. 设置密码重置

同样在 Email 提供商设置中启用密码重置功能。

### 3. 数据库备份

定期在 **Database** > **Backups** 中备份数据库。

### 4. 性能优化

- 为大型查询添加适当的索引
- 使用 Supabase 提供实时订阅来实现实时更新

***

## 下一步

设置完成后，你可以：

1. 将现有的家谱数据导入数据库
2. 开发前端界面
3. 配置域名（可选，使用 Vercel、Netlify 等部署
4. 设置自定义域名

如有任何问题，请参考 Supabase 官方文档：<https://supabase.com/docs>
