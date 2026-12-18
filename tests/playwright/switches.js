// The KRI cell controls from gsm.vizr's kriCellMarks.js: an "Actions within 90
// days" Off/On switch and a "Points in <score>" Off/Shading/Numbers/Both switch.
// Both start Off.
const actionsSwitch = (scope) => scope.getByRole('group', { name: 'Actions within 90 days' });
const pointsSwitch = (scope, label = 'Adjusted Risk Score') =>
  scope.getByRole('group', { name: `Points in ${label}` });
const pick = (group, name) => group.getByRole('button', { name, exact: true }).click();
const isPicked = (group, name) => group.getByRole('button', { name, exact: true });

// Most specs read marks and shading, so they turn on whichever switches exist.
async function showMarksAndShading(scope) {
  if (await actionsSwitch(scope).count()) await pick(actionsSwitch(scope), 'On');
  if (await pointsSwitch(scope).count()) await pick(pointsSwitch(scope), 'Shading');
}

module.exports = { actionsSwitch, pointsSwitch, pick, isPicked, showMarksAndShading };
