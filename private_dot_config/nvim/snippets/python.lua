return {
    -- Format todo for python.
    s("todo", fmt("# TODO", { })),

    -- main() boiler-plate for executable scripts.
    s("main", fmt([[
        import argparse
        import sys


        def parse_args(args):
            parser = argparse.ArgumentParser()
            parser.add_argument({})
            return parser.parse_args(args)


        def main(args):
            args = parse_args(args)
            return


        if __name__ == '__main__':
            main(sys.argv[1:])
        ]], { i(1) })),

    -- Function skeleton.
    s("def", fmt([[
        def {}({}):
            return {}


        ]], { i(1, "function"), i(2), i(3, "None"), })),

    -- New cell in jupynium notebook
    s("###",
        c(1, {
            -- Code cell
            { t("# %%"), i(1) },
            -- Markdown cell
            fmt([[
                # %% [md]
                """
                {}
                """
            ]], { i(1) }),
        })

    ),

    -- Skeleton for a new marimo notebook file.
    s("mskel", fmt([[
        import marimo

        app = marimo.App()


        @app.cell
        def _():
            {}
            return


        if __name__ == "__main__":
            app.run()
        ]], { i(1, "pass") })),

    -- New cell in a marimo notebook. Press <c-l> to cycle the cell type.
    s("mcell",
        c(1, {
            -- Code cell
            fmt([[
                @app.cell
                def _():
                    {}
                    return


                ]], { i(1, "pass") }),
            -- Code cell with the source hidden in the UI
            fmt([[
                @app.cell(hide_code=True)
                def _():
                    {}
                    return


                ]], { i(1, "pass") }),
            -- Markdown cell
            fmt([[
                @app.cell(hide_code=True)
                def _(mo):
                    mo.md(r"""
                    {}
                    """)
                    return


                ]], { i(1) }),
            -- SQL cell (DuckDB via mo.sql)
            fmt([[
                @app.cell
                def _(mo):
                    {} = mo.sql(
                        f"""
                        {}
                        """
                    )
                    return ({},)


                ]], { i(1, "df"), i(2, "SELECT * FROM"), rep(1) }),
        })
    ),
}
