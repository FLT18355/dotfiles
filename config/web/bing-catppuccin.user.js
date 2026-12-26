// ==UserScript==
// @name         Bing Catppuccin Mocha
// @namespace    http://tampermonkey.net/
// @version      11.0
// @description  彻底覆盖 Bing 所有角落的黑色模块、红色高亮，统一为优雅的 Catppuccin Mocha
// @author       You
// @match        *://*.bing.com/*
// @grant        GM_addStyle
// @run-at       document-start
// ==/UserScript==

(function () {
    'use strict';

    // Catppuccin Mocha 色板
    const c = {
        base: '#1e1e2e',      // 最底层背景
        mantle: '#181825',    // 导航栏、底栏
        surface0: '#313244',  // 卡片背景
        surface1: '#45475a',  // 边框、悬停背景
        surface2: '#585b70',  // 更亮的悬停
        text: '#cdd6f4',      // 主文字
        subtext: '#a6adc8',   // 次要文字
        mauve: '#cba6f7',     // 主紫
        lavender: '#b4befe',  // 淡紫
        pink: '#f5c2e7',      // 粉紫
        red: '#f38ba8'        // 错误/警告
    };

    // ==========================================
    // CSS 强制覆盖
    // ==========================================
    const css = `
        /* ===== 1. 全局基础底色 ===== */
        html, body, #b_content, #b_results, #b_context, #b_footer {
            background-color: ${c.base} !important;
            color: ${c.text} !important;
        }
        
        /* 清空可能残留的白色/灰色块 */
        div, nav, main {
            border-color: ${c.surface1} !important;
        }

        /* ===== 2. 顶栏与搜索框 ===== */
        #b_header {
            background-color: ${c.mantle} !important;
            border-bottom: 1px solid ${c.surface1} !important;
        }
        #sb_form, .b_searchboxForm {
            background-color: ${c.surface0} !important;
            border-radius: 24px !important;
            border: 1px solid ${c.surface1} !important;
            transition: all 0.3s;
        }
        #sb_form:focus-within {
            border-color: ${c.mauve} !important;
            box-shadow: 0 0 8px rgba(203, 166, 247, 0.4) !important;
        }
        #sb_form_q { color: ${c.text} !important; background: transparent !important; }
        #search_icon { color: ${c.mauve} !important; }

        /* 彻底隐藏下拉搜索建议与残留黑块 */
        #sa_ans, .sa_as, #sw_as, .autocomplete_completionListElement, .sb_form_placeholder, .below_sbox, .bottom_row {
            display: none !important;
            visibility: hidden !important;
        }

        /* ===== 3. 通用搜索结果卡片（包揽所有模块） ===== */
        li.b_algo, .b_ans, .b_vidAns, .b_deep, .b_rs, #brsv3 {
            background-color: ${c.surface0} !important;
            border-radius: 12px !important;
            border: 1px solid ${c.surface1} !important;
            padding: 16px !important;
            margin-bottom: 16px !important;
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.2) !important;
            transition: border-color 0.2s;
        }
        li.b_algo:hover, .b_ans:hover, .b_vidAns:hover {
            border-color: ${c.mauve} !important;
        }

        /* 卡片内各种文字和链接颜色 */
        .b_algo h2 a, .b_algo h2, .b_vidAns h2 {
            color: ${c.mauve} !important;
            font-weight: 600 !important;
        }
        .b_algo h2 a:hover, .b_algo h2:hover {
            color: ${c.lavender} !important;
            text-decoration: underline !important;
        }
        .b_algo .b_caption p, .b_vidAns .b_caption p, .b_deep p, .b_snippet {
            color: ${c.text} !important;
            line-height: 1.6 !important;
        }
        .b_algo cite, .b_vidAns cite {
            color: ${c.pink} !important;
        }

        /* ===== 4. 爆杀红色/黑色高亮（截图中的问题） ===== */
        /* 接管所有 em, strong, b 标签，以及 Bing 可能用 span 写死的颜色 */
        em, strong, b, .b_algo strong, .b_algo em {
            color: ${c.mauve} !important;
            background-color: transparent !important;
            font-weight: bold !important;
        }
        
        /* 针对截图1中的 GitHub 代码块/选项卡 */
        .b_deep .b_factrow, .b_deep .b_vlist, .b_deep .b_snip {
            background-color: ${c.base} !important;
            border: 1px solid ${c.surface1} !important;
            border-radius: 8px !important;
            padding: 10px !important;
            margin-top: 8px !important;
        }
        
        /* ===== 5. 截图1、2中的各种小图标背景 ===== */
        /* Bing 默认给网站图标加了黑色或灰色底，直接抹除 */
        .b_attribution img, .b_algo .b_icn, img.favicon, .b_attribution .b_icn {
            background-color: transparent !important;
            background: transparent !important;
            filter: none !important;
            mix-blend-mode: normal !important;
        }

        /* ===== 6. 侧边栏与相关搜索（药丸按钮） ===== */
        .b_rs .b_suggestion {
            background-color: ${c.base} !important;
            border: 1px solid ${c.surface1} !important;
            border-radius: 20px !important;
            color: ${c.text} !important;
            margin: 4px !important;
            transition: all 0.2s;
        }
        .b_rs .b_suggestion:hover {
            border-color: ${c.mauve} !important;
            color: ${c.mauve} !important;
        }
        .b_rs strong, .b_rs b {
            color: ${c.mauve} !important;
        }

        /* ===== 7. 视频卡片特殊处理（截图2） ===== */
        .b_vidAns .b_vidAns_title, .b_vidAns .b_title {
            color: ${c.mauve} !important;
        }
        .b_vidAns .b_snippet, .b_vidAns .b_attribution cite {
            color: ${c.subtext} !important;
        }
        /* 视频缩略图圆角 */
        .b_vidAns .vtv2, .b_vidAns .mimg, .dg_u img {
            border-radius: 8px !important;
        }

        /* ===== 8. 翻页器与底栏 ===== */
        #b_results .b_pag a {
            background-color: ${c.surface0} !important;
            color: ${c.text} !important;
            border: 1px solid ${c.surface1} !important;
            border-radius: 8px !important;
        }
        #b_results .b_pag a:hover {
            border-color: ${c.mauve} !important;
            color: ${c.mauve} !important;
        }
        #b_results .b_pag .sb_pagS {
            background-color: ${c.mauve} !important;
            color: ${c.base} !important;
            border-color: ${c.mauve} !important;
        }
        .b_footer {
            background-color: ${c.mantle} !important;
            border-top: 1px solid ${c.surface1} !important;
            color: ${c.subtext} !important;
        }

        /* ===== 9. 图片搜索页面的背景网格 ===== */
        .imgpt, .iusc, .mimg, #detailPage, .dgControl {
            background-color: ${c.base} !important;
            border-radius: 8px !important;
        }
    `;

    if (typeof GM_addStyle !== 'undefined') { GM_addStyle(css); }
    else { const s = document.createElement('style'); s.textContent = css; document.head.appendChild(s); }

    // ==========================================
    // JavaScript 动态清理（处理动态加载和顽固内联）
    // ==========================================
    function cleanUp() {
        // 1. 暴力移除残留的黑块
        document.querySelectorAll('.b_msg, li.b_msg, .b_no').forEach(el => el.remove());

        // 2. 暴力覆盖所有带有红色或黑色内联样式的关键词
        document.querySelectorAll('em, strong, b').forEach(el => {
            el.style.setProperty('color', c.mauve, 'important');
            el.style.setProperty('background-color', 'transparent', 'important');
        });

        // 3. 清理搜索结果中的所有黑色背景小图标
        document.querySelectorAll('.b_attribution img, .b_algo img').forEach(img => {
            img.style.setProperty('background', 'transparent', 'important');
            img.style.setProperty('background-color', 'transparent', 'important');
        });

        // 4. 强行干掉搜索框背景可能存在的奇怪内联样式
        const searchForm = document.querySelector('#sb_form, .b_searchboxForm');
        if (searchForm) {
            searchForm.style.setProperty('background-color', c.surface0, 'important');
        }
    }

    // 页面加载时执行一次
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', cleanUp);
    } else {
        cleanUp();
    }

    // 监听 DOM 变化，防止 Bing 异步加载后又把红字/黑块塞回来
    const observer = new MutationObserver(() => { cleanUp(); });
    const startObserving = () => {
        if (document.body) {
            observer.observe(document.body, { childList: true, subtree: true });
        } else {
            setTimeout(startObserving, 100);
        }
    };
    startObserving();

})();