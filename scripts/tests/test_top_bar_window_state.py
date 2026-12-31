import importlib.machinery
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
state = importlib.machinery.SourceFileLoader('alvarium_top_bar_window_state', str(ROOT / 'top-bar-window-state')).load_module()


def monitor(active='2', special=''):
    return {'id': 0, 'name': 'HDMI-A-1', 'x': 0, 'y': 0, 'width': 1920, 'height': 1080, 'scale': 1, 'reserved': [0, 40, 0, 0],
            'activeWorkspace': {'id': int(active), 'name': active}, 'specialWorkspace': {'address': '', 'type': '', 'name': special}}


def window(workspace, filling=True):
    # Hyprland gives special workspaces a name but no id.
    place = {'name': workspace} if workspace.startswith('special:') else {'id': int(workspace), 'name': workspace}
    return {'mapped': True, 'monitor': 0, 'workspace': place, 'at': [0, 40], 'size': [1920, 1040] if filling else [900, 600]}


class TopBarWindowStateTests(unittest.TestCase):
    def test_a_window_in_a_special_workspace_does_not_break_the_check(self):
        clients = [window('special:magic'), window('2', filling=False)]
        self.assertEqual(state.filled_monitors([monitor()], clients), [])

    def test_a_filling_window_on_the_active_workspace_fills_the_monitor(self):
        self.assertEqual(state.filled_monitors([monitor()], [window('1'), window('2')]), ['HDMI-A-1'])
        self.assertEqual(state.filled_monitors([monitor()], [window('1')]), [])

    def test_an_open_special_workspace_is_what_the_monitor_shows(self):
        clients = [window('special:magic'), window('2', filling=False)]
        self.assertEqual(state.filled_monitors([monitor(special='special:magic')], clients), ['HDMI-A-1'])


if __name__ == '__main__':
    unittest.main()
