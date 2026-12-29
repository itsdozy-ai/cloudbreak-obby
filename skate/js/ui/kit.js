// Small helpers that every screen uses.
import { word } from './letters.js'; import { ICON, swipe } from './art.js';
export const esc = s => String(s ?? '').replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
export const num = n => Math.round(n).toLocaleString('en-US');
export const make = (doc, cls, html = '', tag = 'div') => { const e = doc.createElement(tag); e.className = cls; e.innerHTML = html; return e; };
/** A line of a menu: painted letters, with a brush stroke behind when chosen. */
export const item = (text, act, cls = '', attr = '') => `<button class="mi ${cls}" data-do="${act}" ${attr}>${swipe}${word(text, { rough: 1.6, edge: 9 })}</button>`;
/** A button that looks like a sticker. */
export const sticker = (text, act, cls = '', attr = '', icon = '') => `<button class="stk ${cls}" data-do="${act}" ${attr}>${icon ? ICON[icon] : ''}<span>${esc(text)}</span></button>`;
export const icon = (name, act, label, cls = '') => `<button class="ib ${cls}" data-do="${act}" aria-label="${esc(label)}">${ICON[name]}</button>`;
/** The frame around a full screen: back button, painted title, room for tools, and the part that scrolls. */
export const frame = (title, { tools = '', side = '' } = {}) => `<div class="sheet"><header class="top">${icon('back', 'back', 'Back', 'ib-back')}<h1>${word(title, { rough: 2, hop: 5 })}</h1><div class="tools">${tools}</div></header><div class="body" data-scroll>${side}</div></div>`;
export const FAMILIES = [['basic', 'Basics'], ['flip', 'Flips'], ['grab', 'Grabs'], ['air', 'Vert airs'], ['grind', 'Grinds'], ['slide', 'Slides'], ['lip', 'Lip tricks'], ['plant', 'Handplants'], ['footplant', 'Foot plants'], ['manual', 'Manuals'], ['freestyle', 'Freestyle']];
export const site = u => { const m = /https?:\/\/(?:www\.|en\.)?([^/]+)/.exec(u || ''); return m ? m[1] : ''; };
/** How hard a trick is, one to ten, as ten cuts of tape. */
export const hard = n => `<span class="hard" role="img" aria-label="Difficulty ${n} of 10" style="--n:${n}"></span>`;
