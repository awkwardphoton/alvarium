#!/usr/bin/env python3
import importlib.machinery
import importlib.util
from pathlib import Path
import unittest
loader=importlib.machinery.SourceFileLoader('bar_state',str(Path(__file__).resolve().parents[1]/'top-bar-window-state'))
spec=importlib.util.spec_from_loader(loader.name,loader)
state=importlib.util.module_from_spec(spec);loader.exec_module(state)
class ShelfStateTests(unittest.TestCase):
    def setUp(self):
        self.monitor={'id':0,'name':'fixture','width':1920,'height':1080,'scale':1,'x':0,'y':0,'reserved':[0,36,0,56],'activeWorkspace':{'id':1}}
        self.client={'mapped':True,'hidden':False,'monitor':0,'workspace':{'id':1},'at':[0,36],'size':[1920,988],'fullscreen':0}
    def test_gapless_fills(self):
        self.assertEqual(state.filled_monitors([self.monitor],[self.client]),['fixture'])
    def test_tiled_or_empty_floats(self):
        self.client['size']=[940,988]
        self.assertEqual(state.filled_monitors([self.monitor],[self.client]),[])
        self.assertEqual(state.filled_monitors([self.monitor],[]),[])
    def test_fullscreen_fills(self):
        self.client['fullscreen']=2;self.client['at']=[0,0];self.client['size']=[1920,1080]
        self.assertEqual(state.filled_monitors([self.monitor],[self.client]),['fixture'])
    def test_other_workspace_or_hidden_does_not_fill(self):
        self.client['workspace']={'id':2}
        self.assertEqual(state.filled_monitors([self.monitor],[self.client]),[])
        self.client['workspace']={'id':1};self.client['hidden']=True
        self.assertEqual(state.filled_monitors([self.monitor],[self.client]),[])
    def test_special_workspace(self):
        self.monitor['specialWorkspace']={'id':-98};self.client['workspace']={'id':-98}
        self.assertEqual(state.filled_monitors([self.monitor],[self.client]),['fixture'])
if __name__=='__main__':unittest.main()
