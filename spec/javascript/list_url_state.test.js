/**
 * List state in the URL (config.list_url_state): sorting and paging fetch the list as a turbo
 * stream, so without this the address bar keeps the unsorted first page and a reload, Back or a
 * shared link loses the order and the page the user was on.
 */

import {
  fetchTurboContent,
  listStateUrl,
  listUrlStateFor,
  recordListState,
} from '../../lib/flexi_admin/javascript/utils';

const flushPromises = () => new Promise((resolve) => setTimeout(resolve, 0));

describe('list state in the URL', () => {
  beforeEach(() => {
    history.replaceState(null, '', '/admin/users?q=bali');
    delete window.Turbo;
    global.Turbo = { renderStreamMessage: jest.fn() };
  });

  afterEach(() => {
    document.body.innerHTML = '';
    delete global.Turbo;
    delete global.fetch;
    history.replaceState(null, '', '/');
  });

  describe('listStateUrl', () => {
    const here = 'http://localhost/admin/users?q=bali';

    it('takes sort, order, page and size from the list request and keeps the filters already in the URL', () => {
      const url = listStateUrl('/admin/users?fa_sort=email&fa_order=desc&fa_page=3&fa_per_page=24&fa_scope=users&fa_frame=users&q=bali', here);

      expect(url.pathname).toBe('/admin/users');
      expect(Object.fromEntries(url.searchParams)).toEqual({
        q: 'bali', fa_sort: 'email', fa_order: 'desc', fa_page: '3', fa_per_page: '24',
      });
    });

    it('leaves out the frame / scope plumbing, which means nothing to a full page load', () => {
      const url = listStateUrl('/admin/users?fa_sort=email&fa_order=asc&fa_scope=users&fa_frame=users', here);

      expect(url.searchParams.has('fa_scope')).toBe(false);
      expect(url.searchParams.has('fa_frame')).toBe(false);
    });

    describe('the third header click goes back to the list\'s own order', () => {
      it('drops the sort from the URL instead of remembering "default"', () => {
        const url = listStateUrl('/admin/users?fa_sort=email&fa_order=default',
                                 'http://localhost/admin/users?fa_sort=email&fa_order=desc');

        expect(url.search).toBe('');
      });
    });

    it('drops fa_page=1 (the first page is what a bare URL shows), e.g. after changing the page size', () => {
      const url = listStateUrl('/admin/users?fa_page=1&fa_per_page=48',
                               'http://localhost/admin/users?fa_page=4');

      expect(Object.fromEntries(url.searchParams)).toEqual({ fa_per_page: '48' });
    });

    describe('a list embedded in a detail page fetches another controller\'s index', () => {
      it('leaves the detail page URL alone, whose page would not apply the sort on reload', () => {
        expect(listStateUrl('/admin/comments?fa_sort=body&fa_order=asc&fa_parent=gid',
                            'http://localhost/admin/users/1')).toBeNull();
      });
    });

    it('returns null when nothing changed, so no duplicate history entry is pushed', () => {
      expect(listStateUrl('/admin/users?fa_page=2', 'http://localhost/admin/users?fa_page=2')).toBeNull();
    });
  });

  describe('listUrlStateFor', () => {
    it('reads the mode off the list frame around the clicked element', () => {
      document.body.innerHTML = '<turbo-frame data-fa-url-state="replace"><a id="link"></a></turbo-frame>';
      expect(listUrlStateFor(document.getElementById('link'))).toBe('replace');
    });

    describe('a host that did not opt in (no attribute)', () => {
      it('is off', () => {
        document.body.innerHTML = '<turbo-frame><a id="link"></a></turbo-frame>';
        expect(listUrlStateFor(document.getElementById('link'))).toBeNull();
      });
    });
  });

  describe('recordListState through Turbo\'s history', () => {
    let turboHistory;
    let view;

    beforeEach(() => {
      turboHistory = { push: jest.fn(), replace: jest.fn() };
      view = { lastRenderedLocation: new URL('http://localhost/admin/users?q=bali') };
      window.Turbo = { session: { history: turboHistory, view } };
    });

    it('"advance" pushes an entry, so Back returns to the previous sort as a Turbo restoration visit', () => {
      recordListState('/admin/users?fa_sort=email&fa_order=asc', 'advance');

      expect(turboHistory.push).toHaveBeenCalledWith(expect.objectContaining({
        href: 'http://localhost/admin/users?q=bali&fa_sort=email&fa_order=asc',
      }));
      expect(turboHistory.replace).not.toHaveBeenCalled();
    });

    it('"replace" rewrites the current entry, so Back leaves the list', () => {
      recordListState('/admin/users?fa_page=2', 'replace');

      expect(turboHistory.replace).toHaveBeenCalled();
      expect(turboHistory.push).not.toHaveBeenCalled();
    });

    it('moves Turbo\'s rendered location too, or the page snapshot would be cached under the unsorted URL', () => {
      recordListState('/admin/users?fa_page=2', 'advance');

      expect(view.lastRenderedLocation.href).toBe('http://localhost/admin/users?q=bali&fa_page=2');
    });
  });

  describe('fetchTurboContent', () => {
    const click = (target) => ({ preventDefault: jest.fn(), currentTarget: target });

    beforeEach(() => {
      global.fetch = jest.fn(() => Promise.resolve({ ok: true, text: () => Promise.resolve('<turbo-stream></turbo-stream>') }));
    });

    describe('a host that opted in', () => {
      it('renders the stream and writes the new page into the URL', async () => {
        document.body.innerHTML = '<turbo-frame data-fa-url-state="advance"><a id="next"></a></turbo-frame>';

        fetchTurboContent(click(document.getElementById('next')), '/admin/users?fa_page=2&fa_frame=users');
        await flushPromises();

        expect(global.Turbo.renderStreamMessage).toHaveBeenCalled();
        expect(window.location.search).toBe('?q=bali&fa_page=2');
      });

      it('keeps the URL when the server answered with an error, so a reload does not repeat it', async () => {
        global.fetch = jest.fn(() => Promise.resolve({ ok: false, text: () => Promise.resolve('') }));
        document.body.innerHTML = '<turbo-frame data-fa-url-state="advance"><a id="next"></a></turbo-frame>';

        fetchTurboContent(click(document.getElementById('next')), '/admin/users?fa_page=2');
        await flushPromises();

        expect(window.location.search).toBe('?q=bali');
      });
    });

    describe('a host that did not opt in (the default)', () => {
      it('leaves the URL as it was before this feature', async () => {
        document.body.innerHTML = '<turbo-frame><a id="next"></a></turbo-frame>';

        fetchTurboContent(click(document.getElementById('next')), '/admin/users?fa_page=2');
        await flushPromises();

        expect(global.Turbo.renderStreamMessage).toHaveBeenCalled();
        expect(window.location.search).toBe('?q=bali');
      });
    });
  });
});
