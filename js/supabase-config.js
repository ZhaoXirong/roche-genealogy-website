// ============================================
// Supabase 配置文件
// 使用前请先在 Supabase Dashboard 获取配置信息
// ============================================

// 请在以下位置填入你的 Supabase 配置
const SUPABASE_URL = 'ncrxcpirpdpunhnwffxa';      // 例如: https://xxxxx.supabase.co
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5jcnhjcGlycGRwdW5obndmZnhhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODAwNzA5NTQsImV4cCI6MjA5NTY0Njk1NH0.ADq11-kSw13N9pbZWheU2miRqi-xH_0LxKtd4wDDt-U';

// ============================================
// 不要修改以下内容
// ============================================

let supabase = null;

// 初始化 Supabase
function initSupabase() {
    if (typeof supabase !== 'undefined' && window.supabase) {
        supabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
    }
    return supabase;
}

// 获取 Supabase 实例
function getSupabase() {
    if (!supabase) {
        initSupabase();
    }
    return supabase;
}

// 用户状态管理
let currentUser = null;
let currentUserProfile = null;

// 获取当前登录用户
async function getCurrentUser() {
    const sb = getSupabase();
    if (!sb) return null;
    
    try {
        const { data: { user } } = await sb.auth.getUser();
        currentUser = user;
        return user;
    } catch (error) {
        console.error('获取用户失败:', error);
        return null;
    }
}

// 获取当前用户资料
async function getCurrentUserProfile() {
    const user = await getCurrentUser();
    if (!user) return null;
    
    const sb = getSupabase();
    try {
        const { data, error } = await sb
            .from('user_profiles')
            .select('*')
            .eq('id', user.id)
            .single();
        
        if (error) throw error;
        currentUserProfile = data;
        return data;
    } catch (error) {
        console.error('获取用户资料失败:', error);
        return null;
    }
}

// 检查用户角色
function hasRole(roles) {
    if (!currentUserProfile) return false;
    if (typeof roles === 'string') {
        return currentUserProfile.role === roles;
    }
    return roles.includes(currentUserProfile.role);
}

// 检查是否是已审批会员
function isApprovedMember() {
    return currentUserProfile && currentUserProfile.is_approved_member === true;
}

// 登出
async function signOut() {
    const sb = getSupabase();
    await sb.auth.signOut();
    currentUser = null;
    currentUserProfile = null;
    window.location.reload();
}

// 检查是否已初始化
function isConfigured() {
    return SUPABASE_URL !== 'YOUR_SUPABASE_URL' && 
           SUPABASE_ANON_KEY !== 'YOUR_SUPABASE_ANON_KEY';
}

// 显示配置提示
function showConfigNotice() {
    if (!isConfigured()) {
        const notice = document.createElement('div');
        notice.style.cssText = `
            position: fixed;
            top: 20px;
            left: 50%;
            transform: translateX(-50%);
            background: #ffc107;
            color: #333;
            padding: 15px 30px;
            border-radius: 8px;
            z-index: 9999;
            font-weight: bold;
            max-width: 90%;
        `;
        notice.innerHTML = `
            ⚠️ 请在 <code>js/supabase-config.js</code> 中配置你的 Supabase 信息
        `;
        document.body.appendChild(notice);
    }
}

// 初始化检查
document.addEventListener('DOMContentLoaded', () => {
    if (!isConfigured()) {
        showConfigNotice();
    } else {
        initSupabase();
    }
});

// 导出
if (typeof module !== 'undefined') {
    module.exports = {
        getSupabase,
        getCurrentUser,
        getCurrentUserProfile,
        hasRole,
        isApprovedMember,
        signOut,
        initSupabase
    };
}
