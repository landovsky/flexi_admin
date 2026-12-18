/**
 * Add-row controller: clones the last row of a dynamic-rows container. The form helpers give each
 * input the id its label points to (derived from the name), so a clone must follow the renumbered
 * name instead of duplicating the original row's ids.
 */

import { Application } from '@hotwired/stimulus';
import AddRowController from '../../../lib/flexi_admin/javascript/controllers/add_row_controller';

describe('AddRowController', () => {
  let application;

  beforeEach(async () => {
    document.body.innerHTML = `
      <form data-controller="add-row">
        <div class="dynamic-rows">
          <div class="form-row">
            <label for="items_0_name">Položka 0</label>
            <input name="items[0][name]" id="items_0_name" value="Lavička">
            <input name="items[0][note]" id="custom-note" value="x">
          </div>
        </div>
        <button type="button" data-action="click->add-row#add" data-add-row-container-value=".dynamic-rows"
                data-add-row-template-selector-value=".dynamic-rows > .form-row">+</button>
      </form>`;
    application = Application.start();
    application.register('add-row', AddRowController);
    await Promise.resolve();
    document.querySelector('button').click();
  });

  afterEach(() => {
    application.stop();
    document.body.innerHTML = '';
  });

  const rows = () => document.querySelectorAll('.dynamic-rows > .form-row');

  it('gives the new row the id of its new name, so no id appears twice on the page', () => {
    const input = rows()[1].querySelector('input[name="items[1][name]"]');

    expect(input.id).toBe('items_1_name');
    expect(document.querySelectorAll('#items_0_name')).toHaveLength(1);
  });

  it("points the new row's label at its own input, not back at the first row", () => {
    expect(rows()[1].querySelector('label').htmlFor).toBe('items_1_name');
    expect(rows()[0].querySelector('label').htmlFor).toBe('items_0_name');
  });

  it('leaves an id the host set by hand alone (it was not derived from the name)', () => {
    expect(rows()[1].querySelector('input[name="items[1][note]"]').id).toBe('custom-note');
  });
});
