document.addEventListener('DOMContentLoaded', function() {
	// Resource search
	var searchInput = document.getElementById('resourceSearch');
	if (searchInput) {
		searchInput.addEventListener('input', filterResources);
		searchInput.addEventListener('keydown', function(e) {
			if (e.keyCode == 27) {
				this.value = '';
				filterResources();
			}
		});
	}

	// Resource sorting
	initSortPickers();
});

function filterResources(){
	var search = document.getElementById('resourceSearch');
	var filter = search ? search.value.trim().toUpperCase() : '';
	document.querySelectorAll('.resource-panel').forEach(function(panel) {
		var text = panel.querySelector('.resource-name').textContent + ' ' +
			panel.dataset.sortUri + ' ' + panel.dataset.group;
		panel.style.display = text.toUpperCase().indexOf(filter) > -1 ? '' : 'none';
	});
	document.querySelectorAll('.resource-group').forEach(function(group) {
		var visible = Array.prototype.some.call(group.querySelectorAll('.resource-panel'), function(panel) {
			return panel.style.display !== 'none';
		});
		group.style.display = visible ? '' : 'none';
		// Reveal search results, then restore the user's collapsed groups on clear.
		if (filter) {
			if (!group.hasAttribute('data-filter-open')) group.dataset.filterOpen = group.open;
			if (visible) group.open = true;
		} else if (group.hasAttribute('data-filter-open')) {
			group.open = group.dataset.filterOpen === 'true';
			group.removeAttribute('data-filter-open');
		}
	});
}

function initSortPickers() {
	document.querySelectorAll('.sort-picker').forEach(function(picker) {
		var storeKey = picker.dataset.storeKey;
		var accordion = picker.closest('section').querySelector('#resourcesAccordion');
		if (!accordion) return;
		var groupControls = picker.closest('section').querySelector('.group-controls');

		// Snapshot original (match) order
		var panels = Array.prototype.slice.call(accordion.querySelectorAll('.resource-panel'));
		var groups = Object.create(null);
		panels.forEach(function(panel, i) {
			panel.dataset.sortMatch = i;
		});

		function sortPanels(mode) {
			var sorted = panels.slice();
			if (mode === 'name' || mode === 'group') {
				sorted.sort(function(a, b) {
					if (mode === 'group') {
						var groupOrder = a.dataset.group.localeCompare(b.dataset.group);
						if (groupOrder) return groupOrder;
					}
					return (a.dataset.sortName || '').localeCompare(b.dataset.sortName || '');
				});
			} else if (mode === 'uri') {
				sorted.sort(function(a, b) {
					return (a.dataset.sortUri || '').localeCompare(b.dataset.sortUri || '');
				});
			} else {
				sorted.sort(function(a, b) {
					return Number(a.dataset.sortMatch) - Number(b.dataset.sortMatch);
				});
			}
			Object.keys(groups).forEach(function(name) { groups[name].remove(); });
			sorted.forEach(function(panel) {
				if (mode === 'group') {
					var name = panel.dataset.group;
					if (!groups[name]) {
						var group = document.createElement('details');
						group.className = 'resource-group';
						group.open = true;
						var heading = document.createElement('summary');
						heading.textContent = name;
						group.appendChild(heading);
						groups[name] = group;
					}
					groups[name].appendChild(panel);
					accordion.appendChild(groups[name]);
				} else {
					accordion.appendChild(panel);
				}
			});
			filterResources();
			if (groupControls) groupControls.hidden = mode !== 'group';

			// Show/hide match order hint
			var hint = picker.closest('section').querySelector('.match-order-hint');
			if (hint) {
				hint.style.display = mode === 'match' ? '' : 'none';
			}
		}

		// A remembered choice takes precedence over the API's configured default.
		var modes = ['name', 'uri', 'match', 'group'];
		var defaultView = picker.dataset.defaultView;
		if (modes.indexOf(defaultView) === -1) defaultView = 'name';
		var saved = defaultView;
		try { saved = localStorage.getItem(storeKey) || saved; } catch (e) {}
		if (modes.indexOf(saved) === -1) saved = defaultView;
		picker.querySelectorAll('.sort-btn').forEach(function(btn) {
			btn.classList.toggle('active', btn.dataset.sort === saved);
			btn.setAttribute('aria-pressed', btn.dataset.sort === saved);
		});
		sortPanels(saved);

		if (groupControls) {
			groupControls.querySelectorAll('[data-group-action]').forEach(function(btn) {
				btn.addEventListener('click', function() {
					accordion.querySelectorAll('.resource-group').forEach(function(group) {
						if (group.style.display !== 'none') group.open = btn.dataset.groupAction === 'expand';
					});
				});
			});
		}

		// Click handlers
		picker.querySelectorAll('.sort-btn').forEach(function(btn) {
			btn.addEventListener('click', function() {
				picker.querySelectorAll('.sort-btn').forEach(function(b) {
					b.classList.remove('active');
					b.setAttribute('aria-pressed', 'false');
				});
				btn.classList.add('active');
				btn.setAttribute('aria-pressed', 'true');
				var mode = btn.dataset.sort;
				try { localStorage.setItem(storeKey, mode); } catch (e) {}
				sortPanels(mode);
			});
		});
	});
}
