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

			// Show/hide match order hint
			var hint = picker.closest('section').querySelector('.match-order-hint');
			if (hint) {
				hint.style.display = mode === 'match' ? '' : 'none';
			}
		}

		// Restore saved sort
		var saved = 'name';
		try { saved = localStorage.getItem(storeKey) || saved; } catch (e) {}
		if (['name', 'uri', 'match', 'group'].indexOf(saved) === -1) saved = 'name';
		picker.querySelectorAll('.sort-btn').forEach(function(btn) {
			btn.classList.toggle('active', btn.dataset.sort === saved);
			btn.setAttribute('aria-pressed', btn.dataset.sort === saved);
		});
		sortPanels(saved);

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
