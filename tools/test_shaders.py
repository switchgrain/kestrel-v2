"""Check SDL uniform binding limits against synthetic Slang reflection."""

import unittest

import shaders as generate


def entry(stage, *resources, parameters=()):
    """Slang's reflection of an entry point: each resource is a (name, kind, space, index, used)."""
    return {
        "name": "shade",
        "stage": stage,
        "parameters": list(parameters),
        "bindings": [{"name": name, "binding": {"kind": kind, "space": space, "index": index, "used": used}}
                     for name, kind, space, index, used in resources],
    }


def reflection(*resources):
    """Slang's reflection of a file with these resources, each a (name, kind, space, index)."""
    return {"parameters": [{"name": name, "binding": {"kind": kind, "space": space, "index": index},
                            "type": {"kind": "constantBuffer"}}
                           for name, kind, space, index in resources]}


CAMERA = ("camera", "constantBuffer", 1, 0)
LOOK = ("look", "constantBuffer", 3, 0)
LIGHT = ("light", "constantBuffer", 3, 1)


class UniformBuffers(unittest.TestCase):
    def test_each_stage_counts_the_buffers_in_its_own_space(self):
        vertex = entry("vertex", (*CAMERA, 1), (*LOOK, 0), (*LIGHT, 0))
        fragment = entry("fragment", (*CAMERA, 0), (*LOOK, 1), (*LIGHT, 1))
        self.assertEqual(generate.uniform_buffers(reflection(), vertex), 1)
        self.assertEqual(generate.uniform_buffers(reflection(), fragment), 2)

    def test_a_buffer_in_its_space_is_counted_even_when_unused(self):
        # SDL numbers the buffers from 0, so one that only light uses still needs look's place.
        self.assertEqual(generate.uniform_buffers(reflection(), entry("fragment", (*LOOK, 0), (*LIGHT, 1))), 2)

    def test_a_shader_with_no_resources_has_none(self):
        self.assertEqual(generate.uniform_buffers(reflection(), entry("vertex")), 0)

    def test_using_a_buffer_from_the_other_stages_space_is_refused(self):
        with self.assertRaisesRegex(generate.ShaderError, "'look' in space 3.*space 1"):
            generate.uniform_buffers(reflection(), entry("vertex", (*LOOK, 1)))

    def test_using_a_buffer_in_a_space_sdl_does_not_read_is_refused(self):
        with self.assertRaisesRegex(generate.ShaderError, "'look' in space 2"):
            generate.uniform_buffers(reflection(), entry("fragment", ("look", "constantBuffer", 2, 0, 1)))

    def test_buffers_must_be_numbered_from_0_without_gaps(self):
        with self.assertRaisesRegex(generate.ShaderError, r"at \[1\]"):
            generate.uniform_buffers(reflection(), entry("fragment", (*LIGHT, 1)))
        with self.assertRaisesRegex(generate.ShaderError, r"at \[0, 0\]"):
            generate.uniform_buffers(reflection(), entry("fragment", (*LOOK, 1), ("again", "constantBuffer", 3, 0, 1)))
        with self.assertRaisesRegex(generate.ShaderError, r"at \[0, 2\]"):
            generate.uniform_buffers(reflection(), entry("fragment", (*LOOK, 1), ("far", "constantBuffer", 3, 2, 1)))
        # A gap in the other stage's space is that stage's to report.
        self.assertEqual(generate.uniform_buffers(reflection(), entry("vertex", (*LIGHT, 0))), 0)

    def test_sdl_holds_four_buffers_for_a_stage(self):
        buffers = [(f"b{index}", "constantBuffer", 3, index, 1) for index in range(5)]
        self.assertEqual(generate.uniform_buffers(reflection(), entry("fragment", *buffers[:4])), 4)
        with self.assertRaisesRegex(generate.ShaderError, "5 uniform buffers"):
            generate.uniform_buffers(reflection(), entry("fragment", *buffers))

    def test_using_a_resource_that_is_not_a_uniform_buffer_is_refused(self):
        points = ("points", "shaderResource", 0, 0)
        with self.assertRaisesRegex(generate.ShaderError, "'points', a shaderResource"):
            generate.uniform_buffers(reflection(), entry("vertex", (*points, 1)))
        # One that only another entry point uses is that entry point's to report.
        self.assertEqual(generate.uniform_buffers(reflection(), entry("vertex", (*points, 0))), 0)

    def test_using_an_array_of_buffers_is_refused(self):
        file = reflection(LOOK)
        file["parameters"][0]["type"] = {"kind": "array"}
        with self.assertRaisesRegex(generate.ShaderError, "'look', an array"):
            generate.uniform_buffers(file, entry("fragment", (*LOOK, 1)))

    def test_a_uniform_parameter_of_the_entry_point_is_refused(self):
        tint = {"name": "tint", "binding": {"kind": "uniform", "offset": 0, "size": 16}}
        position = {"name": "position", "semanticName": "SV_POSITION"}
        with self.assertRaisesRegex(generate.ShaderError, "'tint' as a uniform parameter"):
            generate.uniform_buffers(reflection(), entry("fragment", parameters=[position, tint]))
        self.assertEqual(generate.uniform_buffers(reflection(), entry("fragment", parameters=[position])), 0)

    def test_a_stage_other_than_vertex_and_fragment_is_refused(self):
        with self.assertRaisesRegex(generate.ShaderError, "compute"):
            generate.uniform_buffers(reflection(), entry("compute"))


class Bindings(unittest.TestCase):
    def test_bindings_are_listed_in_order_for_comparing_the_two_targets(self):
        one = reflection(LOOK, CAMERA)
        moved = reflection(LOOK, ("camera", "constantBuffer", 1, 1))
        self.assertEqual(generate.bindings(one), [("look", "constantBuffer", 3, 0), ("camera", "constantBuffer", 1, 0)])
        self.assertNotEqual(generate.bindings(one), generate.bindings(moved))
