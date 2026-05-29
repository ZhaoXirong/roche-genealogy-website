-- 罗氏家谱网站 Supabase 数据库设置
-- ============================================

-- 1. 创建用户角色表 (用于扩展 auth.users)
CREATE TABLE IF NOT EXISTS user_profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    username TEXT,
    real_name TEXT,
    member_since TIMESTAMPTZ,
    is_approved_member BOOLEAN DEFAULT false,
    role TEXT DEFAULT 'guest' CHECK (role IN ('guest', 'member', 'genealogy_admin', 'news_admin', 'super_admin')),
    phone TEXT,
    email TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. 创建家谱成员表
CREATE TABLE IF NOT EXISTS family_members (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    generation INTEGER NOT NULL,
    title TEXT,
    spouse TEXT,
    birth_date DATE,
    death_date DATE,
    birth_place TEXT,
    current_residence TEXT,
    occupation TEXT,
    phone TEXT,
    email TEXT,
    photo_url TEXT,
    biography TEXT,
    parent_id INTEGER REFERENCES family_members(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    visibility_level INTEGER DEFAULT 1 CHECK (visibility_level IN (1, 2, 3)) -- 1=公开, 2=会员可见, 3=管理员可见
);

-- 3. 创建成员子女关系表 (用于优化谱系查询)
CREATE TABLE IF NOT EXISTS family_relations (
    id SERIAL PRIMARY KEY,
    parent_id INTEGER REFERENCES family_members(id) ON DELETE CASCADE,
    child_id INTEGER REFERENCES family_members(id) ON DELETE CASCADE,
    relation_type TEXT DEFAULT 'biological',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(parent_id, child_id)
);

-- 4. 创建新闻表
CREATE TABLE IF NOT EXISTS news (
    id SERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    summary TEXT,
    cover_image_url TEXT,
    author_id UUID REFERENCES auth.users(id),
    is_published BOOLEAN DEFAULT false,
    published_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    view_count INTEGER DEFAULT 0
);

-- 5. 创建新闻分类表
CREATE TABLE IF NOT EXISTS news_categories (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. 新闻与分类关联表
CREATE TABLE IF NOT EXISTS news_category_relations (
    id SERIAL PRIMARY KEY,
    news_id INTEGER REFERENCES news(id) ON DELETE CASCADE,
    category_id INTEGER REFERENCES news_categories(id) ON DELETE CASCADE,
    UNIQUE(news_id, category_id)
);

-- 7. 创建会员申请审核表
CREATE TABLE IF NOT EXISTS membership_applications (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    application_date TIMESTAMPTZ DEFAULT NOW(),
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
    reviewed_by UUID REFERENCES auth.users(id),
    reviewed_at TIMESTAMPTZ,
    review_notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- 创建索引以提高查询性能
-- ============================================

CREATE INDEX IF NOT EXISTS idx_family_members_generation ON family_members(generation);
CREATE INDEX IF NOT EXISTS idx_family_members_parent ON family_members(parent_id);
CREATE INDEX IF NOT EXISTS idx_family_relations_parent ON family_relations(parent_id);
CREATE INDEX IF NOT EXISTS idx_family_relations_child ON family_relations(child_id);
CREATE INDEX IF NOT EXISTS idx_news_published ON news(is_published, published_at DESC);
CREATE INDEX IF NOT EXISTS idx_membership_applications_status ON membership_applications(status);

-- ============================================
-- 创建存储桶
-- ============================================
-- 需要在 Supabase Dashboard > Storage 中手动创建以下存储桶:
-- - avatars (用于用户头像)
-- - member-photos (用于家谱成员照片)
-- - news-images (用于新闻图片)

-- ============================================
-- Row Level Security (RLS) 策略
-- ============================================

-- 启用 RLS
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE family_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE family_relations ENABLE ROW LEVEL SECURITY;
ALTER TABLE news ENABLE ROW LEVEL SECURITY;
ALTER TABLE news_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE news_category_relations ENABLE ROW LEVEL SECURITY;
ALTER TABLE membership_applications ENABLE ROW LEVEL SECURITY;

-- ------------------------------
-- user_profiles 表的 RLS 策略
-- ------------------------------

-- 用户可以查看自己的个人资料
CREATE POLICY "Users can view their own profile"
ON user_profiles FOR SELECT
USING (auth.uid() = id);

-- 用户可以更新自己的个人资料
CREATE POLICY "Users can update their own profile"
ON user_profiles FOR UPDATE
USING (auth.uid() = id);

-- 管理员可以查看所有用户资料
CREATE POLICY "Admins can view all profiles"
ON user_profiles FOR SELECT
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('genealogy_admin', 'news_admin', 'super_admin')
    )
);

-- 超级管理员可以更新所有用户资料
CREATE POLICY "Super admins can update all profiles"
ON user_profiles FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role = 'super_admin'
    )
);

-- 新用户可以插入自己的个人资料
CREATE POLICY "Users can insert their own profile"
ON user_profiles FOR INSERT
WITH CHECK (auth.uid() = id);

-- ------------------------------
-- family_members 表的 RLS 策略
-- ------------------------------

-- 所有人可以查看公开信息 (visibility_level = 1)
CREATE POLICY "Everyone can view public members"
ON family_members FOR SELECT
USING (visibility_level = 1);

-- 会员可以查看会员级别信息 (visibility_level <= 2)
CREATE POLICY "Members can view member-level info"
ON family_members FOR SELECT
USING (
    visibility_level <= 2
    AND EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND is_approved_member = true
    )
);

-- 家谱管理员可以查看所有信息 (visibility_level <= 3) 并编辑
CREATE POLICY "Genealogy admins can view and manage all members"
ON family_members FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('genealogy_admin', 'super_admin')
    )
);

-- ------------------------------
-- family_relations 表的 RLS 策略
-- ------------------------------

-- 所有人可以查看关系
CREATE POLICY "Everyone can view relations"
ON family_relations FOR SELECT
USING (true);

-- 家谱管理员可以管理关系
CREATE POLICY "Genealogy admins can manage relations"
ON family_relations FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('genealogy_admin', 'super_admin')
    )
);

-- ------------------------------
-- news 表的 RLS 策略
-- ------------------------------

-- 所有人可以查看已发布的新闻
CREATE POLICY "Everyone can view published news"
ON news FOR SELECT
USING (is_published = true);

-- 新闻管理员和超级管理员可以查看所有新闻
CREATE POLICY "News admins can view all news"
ON news FOR SELECT
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('news_admin', 'super_admin')
    )
);

-- 新闻管理员和超级管理员可以管理新闻
CREATE POLICY "News admins can manage news"
ON news FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('news_admin', 'super_admin')
    )
);

-- ------------------------------
-- news_categories 和 news_category_relations 表的 RLS 策略
-- ------------------------------

-- 所有人可以查看分类
CREATE POLICY "Everyone can view categories"
ON news_categories FOR SELECT
USING (true);

CREATE POLICY "Everyone can view category relations"
ON news_category_relations FOR SELECT
USING (true);

-- 新闻管理员可以管理分类
CREATE POLICY "News admins can manage categories"
ON news_categories FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('news_admin', 'super_admin')
    )
);

CREATE POLICY "News admins can manage category relations"
ON news_category_relations FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('news_admin', 'super_admin')
    )
);

-- ------------------------------
-- membership_applications 表的 RLS 策略
-- ------------------------------

-- 用户可以查看自己的申请
CREATE POLICY "Users can view their own applications"
ON membership_applications FOR SELECT
USING (user_id = auth.uid());

-- 用户可以创建申请
CREATE POLICY "Users can create applications"
ON membership_applications FOR INSERT
WITH CHECK (user_id = auth.uid());

-- 管理员可以查看和管理所有申请
CREATE POLICY "Admins can manage applications"
ON membership_applications FOR ALL
USING (
    EXISTS (
        SELECT 1 FROM user_profiles
        WHERE id = auth.uid()
        AND role IN ('genealogy_admin', 'super_admin')
    )
);

-- ============================================
-- 创建触发器和函数
-- ============================================

-- 自动更新 updated_at 字段的函数
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 为需要的表添加 updated_at 触发器
CREATE TRIGGER update_user_profiles_updated_at BEFORE UPDATE ON user_profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_family_members_updated_at BEFORE UPDATE ON family_members
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_news_updated_at BEFORE UPDATE ON news
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- 自动为新注册用户创建 user_profiles 记录
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
BEGIN
    INSERT INTO public.user_profiles (id, email, username, role, is_approved_member)
    VALUES (new.id, new.email, new.email, 'guest', false);
    RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- 导入现有家谱数据的 SQL (基于你的 family_data.json)
-- ============================================

-- 插入根节点 (通周)
INSERT INTO family_members (id, name, generation, visibility_level) VALUES (1, '通周', 1, 1);

-- 第二代
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (2, '清', 2, 1, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (3, '锦', 2, 1, 1);

-- 第三代
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (4, '元亨', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (5, '元吉', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (6, '元庆', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (7, '元泰', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (8, '元明', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (9, '元良', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (10, '元龙', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (11, '元凤', 3, 2, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (12, '元利', 3, 3, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (13, '元祥', 3, 3, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (14, '元贞', 3, 3, 1);

-- 第四代
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (15, '崇憲', 4, 10, 1);

-- 第五代
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (16, '子济', 5, 15, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (17, '子江', 5, 15, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (18, '子淮', 5, 15, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (19, '子河', 5, 15, 1);

-- 第六代
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (20, '鹄', 6, 16, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (21, '鳯', 6, 18, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (22, '鹏', 6, 18, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (23, '鶓', 6, 18, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (24, '鹜', 6, 18, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (25, '鷺', 6, 18, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (26, '鸶', 6, 18, 1);

-- 第七代
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (27, '衆芳', 7, 20, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (28, '世琮', 7, 20, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (29, '世璘', 7, 20, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (30, '世彦', 7, 22, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (31, '世魁', 7, 22, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (32, '世元', 7, 22, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (33, '世儒', 7, 23, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (34, '世祚', 7, 23, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (35, '世志', 7, 24, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (36, '世哲', 7, 25, 1);

-- 第八代
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (37, '花', 8, 30, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (38, '荟', 8, 31, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (39, '茂', 8, 32, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (40, '蘭', 8, 33, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (41, '葉', 8, 35, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (42, '荇', 8, 36, 1);
INSERT INTO family_members (id, name, generation, parent_id, visibility_level) VALUES (43, '芸', 8, 36, 1);

-- 插入关系数据
INSERT INTO family_relations (parent_id, child_id) VALUES
(1,2), (1,3),
(2,4), (2,5), (2,6), (2,7), (2,8), (2,9), (2,10), (2,11),
(3,12), (3,13), (3,14),
(10,15),
(15,16), (15,17), (15,18), (15,19),
(16,20),
(18,21), (18,22), (18,23), (18,24), (18,25), (18,26),
(20,27), (20,28), (20,29),
(22,30), (22,31), (22,32),
(23,33), (23,34),
(24,35),
(25,36),
(30,37),
(31,38),
(32,39),
(33,40),
(35,41),
(36,42), (36,43);

-- ============================================
-- 创建超级管理员 (需要在 SQL Editor 中手动设置用户 ID)
-- ============================================
-- 示例 (请替换为实际的用户 ID):
-- UPDATE user_profiles 
-- SET role = 'super_admin', is_approved_member = true
-- WHERE id = 'your-user-uuid-here';
